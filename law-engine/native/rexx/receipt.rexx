/* receipt.rexx -- CARTO native lane C receipt capture (Regina REXX 3.9.5)
   Writes one key<TAB>value receipt. Hashes via sha256sum(1) only.
   No authorization is asserted here: governance/accounting values are
   copied verbatim from caller-supplied downstream output, or NOT_REPORTED.

   Usage:
     regina receipt.rexx --out FILE --agent NAME --binary PATH \
       --command CMD... --runtime LABEL --input PATH|NONE --exit N \
       --stdout PATH --stderr PATH --fabric-before V --fabric-after V \
       --governance V --accounting V --txn ID [--time-file FILE]
   Multi-word values run until the next --option.
   cpu/wall/memory are parsed from a GNU /usr/bin/time -v file when
   --time-file names an existing file, else NOT_MEASURED.
   digest = sha256 of every receipt line above the digest line.        */

parse arg rawargs
out=''; agent=''; binary=''; command=''; runtime=''; input='NONE'
exitcode=''; stdoutp=''; stderrp=''; fabB='NOT_REPORTED'; fabA='NOT_REPORTED'
gov='NOT_REPORTED'; acct='NOT_REPORTED'; txn=''; timefile=''
call parse_opts rawargs

if out='' | binary='' | command='' | exitcode='' | txn='' then do
  say 'USAGE: regina receipt.rexx --out F --agent A --binary P --command C... --runtime R --input P|NONE --exit N --stdout P --stderr P --fabric-before V --fabric-after V --governance V --accounting V --txn ID [--time-file F]'
  exit 2
end
if agent='' then agent='UNKNOWN'
if runtime='' then runtime='NOT_REPORTED'
if stdoutp='' then stdoutp='NONE'
if stderrp='' then stderrp='NONE'

binsha = sha256_of(binary)
if input='NONE' then inid='NONE'
else inid = sha256_of(input)

cpu='NOT_MEASURED'; wall='NOT_MEASURED'; mem='NOT_MEASURED'
if timefile \= '' then do
  if file_exists(timefile) then do
    user=''; sys=''; elapsed=''; maxrss=''
    do while lines(timefile) > 0
      l = strip(strip(linein(timefile), 'B', '09'x))
      if pos('User time (seconds):', l) = 1 then user = strip(substr(l, 21))
      if pos('System time (seconds):', l) = 1 then sys = strip(substr(l, 23))
      if pos('Elapsed (wall clock) time', l) = 1 then do
        p = lastpos(':', l)
        /* value after final ': ' of label is h:mm:ss or m:ss; take tail */
        elapsed = word(l, words(l))
      end
      if pos('Maximum resident set size (kbytes):', l) = 1 then
        maxrss = strip(substr(l, 36))
    end
    call lineout timefile
    if user \= '' & sys \= '' then cpu = (user + sys) || 's'
    if elapsed \= '' then wall = elapsed
    if maxrss \= '' then mem = maxrss || 'KB'
  end
end

tab = '09'x
body.0 = 0
call add 'responsible_agent', agent
call add 'carto_revision', 'c5d9c1d'
call add 'binary_path', binary
call add 'binary_sha256', binsha
call add 'command', command
call add 'runtime', runtime
call add 'input_path', input
call add 'input_identity_sha256', inid
call add 'exit_code', exitcode
call add 'stdout_path', stdoutp
call add 'stderr_path', stderrp
call add 'fabric_before', fabB
call add 'fabric_after', fabA
call add 'governance_result', gov
call add 'accounting_result', acct
call add 'txn_id', txn
call add 'cpu_time', cpu
call add 'wall_time', wall
call add 'memory_max_rss', mem
call add 'captured_at', date('S') || 'T' || time()

/* write body, hash it, append digest line */
address system 'rm -f' sq(out)
do i = 1 to body.0
  call lineout out, body.i
end
call lineout out
digest = sha256_of(out)
call lineout out, 'digest' || tab || digest
call lineout out
say 'RECEIPT=' || out
say 'DIGEST=' || digest
exit 0

add: procedure expose body. tab
  parse arg k, v
  n = body.0 + 1
  body.n = k || tab || v
  body.0 = n
  return

sha256_of: procedure
  parse arg path
  tmp = '/tmp/carto-receipt-sha-' || random(0, 99999) || '.txt'
  address system 'sha256sum' sq(path) '>' sq(tmp) '2>/dev/null'
  if RC \= 0 then do
    address system 'rm -f' sq(tmp)
    return 'NOT_PRESENT'
  end
  line = linein(tmp)
  call lineout tmp
  address system 'rm -f' sq(tmp)
  return word(line, 1)

file_exists: procedure
  parse arg path
  address system 'test -f' sq(path)
  return (RC = 0)

sq: procedure
  parse arg s
  out = "'"
  do i = 1 to length(s)
    c = substr(s, i, 1)
    if c = "'" then out = out || "'\''"
    else out = out || c
  end
  return out || "'"

parse_opts: procedure expose out agent binary command runtime input exitcode stdoutp stderrp fabB fabA gov acct txn timefile
  parse arg a
  i = 1; n = words(a)
  do while i <= n
    tok = word(a, i)
    if left(tok, 2) = '--' then do
      key = substr(tok, 3); i = i + 1; val = ''
      do while i <= n & left(word(a, i), 2) \= '--'
        if val = '' then val = word(a, i); else val = val word(a, i)
        i = i + 1
      end
      select
        when key = 'out' then out = val
        when key = 'agent' then agent = val
        when key = 'binary' then binary = val
        when key = 'command' then command = val
        when key = 'runtime' then runtime = val
        when key = 'input' then input = val
        when key = 'exit' then exitcode = val
        when key = 'stdout' then stdoutp = val
        when key = 'stderr' then stderrp = val
        when key = 'fabric-before' then fabB = val
        when key = 'fabric-after' then fabA = val
        when key = 'governance' then gov = val
        when key = 'accounting' then acct = val
        when key = 'txn' then txn = val
        when key = 'time-file' then timefile = val
        otherwise do; say 'UNKNOWN_OPTION=--' || key; exit 2; end
      end
    end
    else do; say 'UNEXPECTED_ARG=' || tok; exit 2; end
  end
  return
