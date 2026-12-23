/* orchestrate.rexx -- CARTO native lane C REXX orchestration (Regina 3.9.5)
   Invokes actual downstream programs, captures exit + stdout/stderr,
   verifies expected output, writes a receipt per executed step
   (receipt.rexx), and keeps a resumable state file.

   Steps, in order:
     kernel  original rexx-glue-kernel.rexx (untouched, path via --kernel)
             actions ROUTE_NOTICE / ROUTE_LEDGER / BUILD_PACKET preserved
     rust    Rust adapter binary (--rust PATH [--rust-args ...])
     prolog  swipl -q -s carto.pl -g GOAL -t halt
             (--carto-pl PATH [--prolog-goal ...])
     cobol   COBOL ledger binary (--cobol PATH [--cobol-input FILE])
     node    node governance adapter (--node-adapter PATH [--node-args ...])
     sf      SF Haskell bridge: --sf-bridge PATH, else
             <stage>/docs/computational-accounting/ledger/sf-bridge
             when present, else NOT_EXECUTED
   A downstream not supplied is NOT_EXECUTED (recorded, never faked).
   A supplied path that does not exist is a hard failure.
   No perl/python subprocess is ever started; such binaries are rejected.
   No authorization is fabricated: governance/accounting results are
   parsed from downstream stdout (GOVERNANCE= / ACCOUNTING= lines)
   or reported NOT_REPORTED.

   Restart recovery: state file is rewritten after every step.
   Re-run with --resume to skip steps already DONE/NOT_EXECUTED whose
   receipt still exists; FAILED/pending steps run again. Without
   --resume or --force an existing state file is refused (exit 4).

   Exit: 0 no step failed, 2 usage, 3 supplied path missing,
         4 state exists, 5 a step failed verification or exited nonzero. */

parse arg rawargs
caseId=''; action='ROUTE_NOTICE'; target='DOCKET_QUEUE'
statefile=''; outdir=''; kernel=''; rust=''; rustargs=''
cartopl=''; prologgoal=''; cobol=''; cobolinput=''
nodeadapter=''; nodeargs=''; sfbridge=''; sfargs=''; stageroot=''
agent=''; txn=''; fabB='NOT_REPORTED'; fabA='NOT_REPORTED'
resume=0; force=0
expect. = ''
call parse_opts rawargs

if agent='' then agent = value('CARTO_AGENT', , 'ENVIRONMENT')
if agent='' then agent='UNKNOWN'
if caseId='' | statefile='' | outdir='' then do
  say 'USAGE: regina orchestrate.rexx --case ID --action ROUTE_NOTICE|ROUTE_LEDGER|BUILD_PACKET --target T --state FILE --outdir DIR --kernel PATH [--rust BIN [--rust-args ...]] [--carto-pl PATH [--prolog-goal ...]] [--cobol BIN [--cobol-input FILE]] [--node-adapter PATH [--node-args ...]] [--sf-bridge PATH] [--stage-root DIR] [--agent NAME] [--txn ID] [--fabric-before V] [--fabric-after V] [--expect-<step> SUBSTR] [--resume|--force]'
  exit 2
end
if \valid_token(caseId) | \valid_token(target) then do
  say 'ERROR=case/target must match [A-Za-z0-9._-]+'; exit 2
end
if action \= 'ROUTE_NOTICE' & action \= 'ROUTE_LEDGER' & action \= 'BUILD_PACKET' then do
  say 'ERROR=unknown action ' || action; exit 2
end
if txn='' then do; parse value time() with hh ':' mm ':' ss; txn = caseId || '-' || date('S') || '-' || hh || mm || ss; end
if prologgoal='' then prologgoal = "writeln(carto_loaded)"

parse source . . scriptpath
scriptdir = dirname(scriptpath)
receiptprog = scriptdir || '/receipt.rexx'
if stageroot='' then stageroot = dirname(dirname(dirname(scriptdir)))

address system 'mkdir -p' sq(outdir) sq(dirname(statefile))

/* ---- state: load or refuse ---- */
st. = ''
if file_exists(statefile) then do
  if \resume & \force then do
    say 'ERROR=state exists, use --resume or --force: ' || statefile
    exit 4
  end
  if resume then do
    do while lines(statefile) > 0
      l = linein(statefile)
      p = pos('=', l)
      if p > 1 then do; k = left(l, p - 1); st.k = substr(l, p + 1); end
    end
    call lineout statefile
    k='case'; if st.k \= '' & st.k \= caseId then do
      say 'ERROR=state case ' || st.k || ' != --case ' || caseId; exit 4
    end
    say 'RESUME=1 STATE=' || statefile
  end
end
k='case'; st.k=caseId; k='action'; st.k=action; k='target'; st.k=target; k='txn'; st.k=txn
call write_state

steps = 'kernel rust prolog cobol node sf'
nExec=0; nNotExec=0; nFail=0; nSkip=0
do si = 1 to words(steps)
  step = word(steps, si)
  ks='step.'||step||'.status'; kr='step.'||step||'.receipt'; prev = st.ks
  if resume & (prev = 'DONE' | prev = 'NOT_EXECUTED') then do
    if prev = 'NOT_EXECUTED' | file_exists(st.kr) then do
      say 'STEP=' || step || ' STATUS=SKIPPED_RESUME PREV=' || prev
      nSkip = nSkip + 1
      iterate
    end
    say 'STEP=' || step || ' STATUS=RERUN_RECEIPT_MISSING'
  end
  call run_step step
  call write_state
  if st.ks = 'FAILED' then do
    nFail = nFail + 1
    leave
  end
  if st.ks = 'NOT_EXECUTED' then nNotExec = nNotExec + 1
  else nExec = nExec + 1
end
call write_state
say 'EXECUTED=' || nExec || ' NOT_EXECUTED=' || nNotExec || ' SKIPPED_RESUME=' || nSkip || ' FAILED=' || nFail
if nFail > 0 then do; say 'WORKFLOW=FAILED'; exit 5; end
say 'WORKFLOW=COMPLETE'
exit 0

/* ---------------- step dispatch ---------------- */
run_step: procedure expose caseId action target outdir kernel rust rustargs cartopl prologgoal cobol cobolinput nodeadapter nodeargs sfbridge sfargs stageroot agent txn fabB fabA receiptprog st. expect.
  parse arg step
  ks='step.'||step||'.status'; ke='step.'||step||'.exit'; kr='step.'||step||'.receipt'
  cmd=''; binary=''; runtime=''; input='NONE'; supplied=1
  select
    when step = 'kernel' then do
      if kernel='' then supplied=0
      else do
        call require_path kernel, step
        cmd = 'regina' sq(kernel) caseId action target
        binary = kernel; runtime = 'Regina-3.9.5'; input = kernel
      end
    end
    when step = 'rust' then do
      if rust='' then supplied=0
      else do
        call require_path rust, step; call reject_interp rust
        cmd = sq(rust); if rustargs \= '' then cmd = cmd rustargs
        binary = rust; runtime = 'native-binary'
      end
    end
    when step = 'prolog' then do
      if cartopl='' then supplied=0
      else do
        call require_path cartopl, step
        cmd = 'swipl -q -s' sq(cartopl) '-g' sq(prologgoal) '-t halt'
        binary = '/usr/bin/swipl'; runtime = 'SWI-Prolog'; input = cartopl
      end
    end
    when step = 'cobol' then do
      if cobol='' then supplied=0
      else do
        call require_path cobol, step; call reject_interp cobol
        cmd = sq(cobol)
        if cobolinput \= '' then do
          call require_path cobolinput, step
          cmd = cmd '<' sq(cobolinput); input = cobolinput
        end
        else cmd = cmd '< /dev/null'
        binary = cobol; runtime = 'GnuCOBOL-native-binary'
      end
    end
    when step = 'node' then do
      if nodeadapter='' then supplied=0
      else do
        call require_path nodeadapter, step
        cmd = 'node' sq(nodeadapter); if nodeargs \= '' then cmd = cmd nodeargs
        binary = '/usr/bin/node'; runtime = 'node'; input = nodeadapter
      end
    end
    when step = 'sf' then do
      sfpath = sfbridge
      if sfpath='' then sfpath = stageroot || '/docs/computational-accounting/ledger/sf-bridge'
      if \file_exists(sfpath) & \dir_exists(sfpath) then supplied=0
      else do
        if dir_exists(sfpath) then sfpath = sfpath || '/sf-bridge'
        if \exec_exists(sfpath) then supplied=0
        else do
          call reject_interp sfpath
          cmd = sq(sfpath); if sfargs \= '' then cmd = cmd sfargs
          binary = sfpath; runtime = 'sf-haskell-bridge'
        end
      end
      if \supplied then say 'SF_BRIDGE=NOT_EXECUTED PATH_ABSENT_OR_NOT_EXECUTABLE=' || sfpath
    end
  end

  if \supplied then do
    st.ks = 'NOT_EXECUTED'; st.ke = 'NOT_EXECUTED'; st.kr = 'NONE'
    say 'STEP=' || step || ' STATUS=NOT_EXECUTED'
    return
  end

  outp = outdir || '/' || caseId || '-' || step || '.out'
  errp = outdir || '/' || caseId || '-' || step || '.err'
  timep = outdir || '/' || caseId || '-' || step || '.time'
  inner = cmd '>' sq(outp) '2>' sq(errp)
  if exec_exists('/usr/bin/time') then
    full = '/usr/bin/time -v -o' sq(timep) 'sh -c' sq(inner)
  else do
    timep = ''
    full = 'sh -c' sq(inner)
  end
  address system full
  drc = RC
  say 'STEP=' || step || ' EXIT=' || drc || ' STDOUT=' || outp || ' STDERR=' || errp

  /* verify captured output */
  verified = (drc = 0)
  outtext = read_all(outp)
  if step = 'kernel' then do
    if pos('STATUS=', outtext) = 0 | pos('UNKNOWN ACTION', outtext) > 0 then verified = 0
    if pos('ACTION=' || action, outtext) = 0 then verified = 0
  end
  exp = expect.step
  if exp \= '' & pos(exp, outtext) = 0 then verified = 0
  say 'STEP=' || step || ' VERIFIED=' || verified

  gov = field_of(outtext, 'GOVERNANCE=')
  acct = field_of(outtext, 'ACCOUNTING=')
  fabAfter = fabA
  fabOut = field_of(outtext, 'FABRIC=')
  if fabOut \= 'NOT_REPORTED' then fabAfter = fabOut

  receiptp = outdir || '/' || caseId || '-' || step || '.receipt.tsv'
  rcmd = 'regina' sq(receiptprog) '--out' sq(receiptp) '--agent' sq(agent) ,
         '--binary' sq(binary) '--runtime' sq(runtime) '--input' sq(input) ,
         '--exit' drc '--stdout' sq(outp) '--stderr' sq(errp) ,
         '--fabric-before' sq(fabB) '--fabric-after' sq(fabAfter) ,
         '--governance' sq(gov) '--accounting' sq(acct) ,
         '--txn' sq(txn || '-' || step)
  if timep \= '' then rcmd = rcmd '--time-file' sq(timep)
  rcmd = rcmd '--command' sq(cmd)
  address system rcmd
  if RC \= 0 then do
    say 'STEP=' || step || ' RECEIPT_FAILED EXIT=' || RC
    verified = 0
  end

  if verified then st.ks = 'DONE'
  else st.ks = 'FAILED'
  st.ke = drc; st.kr = receiptp
  say 'STEP=' || step || ' STATUS=' || st.ks || ' RECEIPT=' || receiptp
  return

require_path: procedure
  parse arg path, step
  address system 'test -e' sq(path)
  if RC \= 0 then do
    say 'ERROR=supplied path missing step=' || step || ' path=' || path
    exit 3
  end
  return

reject_interp: procedure
  parse arg path
  base = lower(basename(path))
  if pos('perl', base) = 1 | pos('python', base) = 1 then do
    say 'ERROR=perl/python subprocess forbidden: ' || path
    exit 3
  end
  return

write_state: procedure expose statefile st. steps
  tmp = statefile || '.tmp'
  address system 'rm -f' sq(tmp)
  k='case'; call lineout tmp, 'case=' || st.k
  k='action'; call lineout tmp, 'action=' || st.k
  k='target'; call lineout tmp, 'target=' || st.k
  k='txn'; call lineout tmp, 'txn=' || st.k
  call lineout tmp, 'updated=' || date('S') || 'T' || time()
  do i = 1 to words(steps)
    s = word(steps, i)
    ks='step.'||s||'.status'; ke='step.'||s||'.exit'; kr='step.'||s||'.receipt'
    if st.ks \= '' then do
      call lineout tmp, ks || '=' || st.ks
      call lineout tmp, ke || '=' || st.ke
      call lineout tmp, kr || '=' || st.kr
    end
  end
  call lineout tmp
  address system 'mv' sq(tmp) sq(statefile)
  return

read_all: procedure
  parse arg path
  text = ''
  if file_exists(path) then do
    do while lines(path) > 0
      text = text || linein(path) || '0a'x
    end
    call lineout path
  end
  return text

field_of: procedure
  parse arg text, key
  p = pos(key, text)
  if p = 0 then return 'NOT_REPORTED'
  rest = substr(text, p + length(key))
  parse var rest val '0a'x .
  return strip(val)

valid_token: procedure
  parse arg s
  if s = '' then return 0
  do i = 1 to length(s)
    c = substr(s, i, 1)
    if pos(c, 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789._-') = 0 then return 0
  end
  return 1

basename: procedure
  parse arg p
  q = lastpos('/', p)
  if q = 0 then return p
  return substr(p, q + 1)

dirname: procedure
  parse arg p
  q = lastpos('/', p)
  if q <= 1 then return '/'
  return substr(p, 1, q - 1)

lower: procedure
  parse arg s
  return translate(s, 'abcdefghijklmnopqrstuvwxyz', 'ABCDEFGHIJKLMNOPQRSTUVWXYZ')

file_exists: procedure
  parse arg path
  address system 'test -f' sq(path)
  return (RC = 0)

dir_exists: procedure
  parse arg path
  address system 'test -d' sq(path)
  return (RC = 0)

exec_exists: procedure
  parse arg path
  address system 'test -x' sq(path)
  return (RC = 0)

sq: procedure
  parse arg s
  o = "'"
  do i = 1 to length(s)
    c = substr(s, i, 1)
    if c = "'" then o = o || "'\''"
    else o = o || c
  end
  return o || "'"

parse_opts: procedure expose caseId action target statefile outdir kernel rust rustargs cartopl prologgoal cobol cobolinput nodeadapter nodeargs sfbridge sfargs stageroot agent txn fabB fabA resume force expect.
  parse arg a
  i = 1; n = words(a)
  do while i <= n
    tok = word(a, i)
    if tok = '--resume' then do; resume = 1; i = i + 1; iterate; end
    if tok = '--force' then do; force = 1; i = i + 1; iterate; end
    if left(tok, 2) = '--' then do
      key = substr(tok, 3); i = i + 1; val = ''
      do while i <= n & left(word(a, i), 2) \= '--'
        if val = '' then val = word(a, i); else val = val word(a, i)
        i = i + 1
      end
      select
        when key = 'case' then caseId = val
        when key = 'action' then action = val
        when key = 'target' then target = val
        when key = 'state' then statefile = val
        when key = 'outdir' then outdir = val
        when key = 'kernel' then kernel = val
        when key = 'rust' then rust = val
        when key = 'rust-args' then rustargs = val
        when key = 'carto-pl' then cartopl = val
        when key = 'prolog-goal' then prologgoal = val
        when key = 'cobol' then cobol = val
        when key = 'cobol-input' then cobolinput = val
        when key = 'node-adapter' then nodeadapter = val
        when key = 'node-args' then nodeargs = val
        when key = 'sf-bridge' then sfbridge = val
        when key = 'sf-args' then sfargs = val
        when key = 'stage-root' then stageroot = val
        when key = 'agent' then agent = val
        when key = 'txn' then txn = val
        when key = 'fabric-before' then fabB = val
        when key = 'fabric-after' then fabA = val
        when left(key, 7) = 'expect-' then do; ek = substr(key, 8); expect.ek = val; end
        otherwise do; say 'UNKNOWN_OPTION=--' || key; exit 2; end
      end
    end
    else do; say 'UNEXPECTED_ARG=' || tok; exit 2; end
  end
  return
