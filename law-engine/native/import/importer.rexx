/* importer.rexx -- CARTO native lane C record importer (Regina REXX 3.9.5)
   Reads ACTUAL record files named on the command line, validates every
   row against schema.tsv, counts accepted rows per category, and writes
   every malformed/incomplete row to a rejects file. It never
   manufactures records: counts are rows read and accepted, nothing else.

   Reconciliation TARGETS (comparison only, never used as counts):
     VO=889  LEAN=41  LEAN16=16  EXEC total (VO+LEAN+LEAN16)=946
     RESIDUAL=133
   Summary reports actual vs target and RECONCILIATION=COMPLETE only
   when every actual equals its target; otherwise INCOMPLETE.

   Record format (TSV, header required, see schema.tsv):
     record_id <TAB> category <TAB> source_path <TAB> source_sha256
               <TAB> status <TAB> detail
     category: VO | LEAN | LEAN16 | RESIDUAL
     status:   CREDITED for VO/LEAN/LEAN16, OPEN for RESIDUAL
     source_sha256: 64 lowercase hex; RESIDUAL may use NONE
     record_id: unique across all input files, [A-Za-z0-9._-]+

   Usage:
     regina importer.rexx --out SUMMARY.tsv --rejects REJECTS.tsv \
       [--cobol-out FIXED.txt] [--allow-partial] FILE [FILE...]
   Exit: 0 complete (or partial with --allow-partial and no rejects),
         2 usage / unreadable input, 3 incomplete vs targets,
         6 rejects present.                                            */

parse arg rawargs
out=''; rejects=''; cobolout=''; allowpartial=0; inputs=''
call parse_opts rawargs
if out='' | rejects='' | inputs='' then do
  say 'USAGE: regina importer.rexx --out SUMMARY.tsv --rejects REJECTS.tsv [--cobol-out FIXED.txt] [--allow-partial] FILE [FILE...]'
  exit 2
end

tab = '09'x
header = 'record_id' || tab || 'category' || tab || 'source_path' || tab || ,
         'source_sha256' || tab || 'status' || tab || 'detail'
target.VO = 889; target.LEAN = 41; target.LEAN16 = 16; target.RESIDUAL = 133
count.VO = 0; count.LEAN = 0; count.LEAN16 = 0; count.RESIDUAL = 0
seen. = 0; nread = 0; naccept = 0; nreject = 0
rej.0 = 0; cob.0 = 0

do fi = 1 to words(inputs)
  file = word(inputs, fi)
  address system 'test -f' sq(file)
  if RC \= 0 then do; say 'ERROR=input not found: ' || file; exit 2; end
  lineno = 0
  do while lines(file) > 0
    line = linein(file); lineno = lineno + 1
    if lineno = 1 then do
      if line \= header then do
        call add_reject file, lineno, 'BAD_HEADER', line
      end
      iterate
    end
    if line = '' then iterate
    nread = nread + 1
    reason = validate(line)
    if reason \= '' then do
      call add_reject file, lineno, reason, line
      iterate
    end
    parse var line rid (tab) cat (tab) spath (tab) ssha (tab) status (tab) detail
    if seen.rid then do
      call add_reject file, lineno, 'DUPLICATE_RECORD_ID', line
      iterate
    end
    seen.rid = 1
    count.cat = count.cat + 1
    naccept = naccept + 1
    /* COBOL-readable fixed width: id(32) category(8) sha256(64) status(10) */
    n = cob.0 + 1
    cob.n = left(rid, 32) || left(cat, 8) || left(ssha, 64) || left(status, 10)
    cob.0 = n
  end
  call lineout file
  if lineno = 0 then call add_reject file, 0, 'EMPTY_FILE', ''
end

execactual = count.VO + count.LEAN + count.LEAN16
complete = (count.VO = target.VO & count.LEAN = target.LEAN & ,
            count.LEAN16 = target.LEAN16 & count.RESIDUAL = target.RESIDUAL & ,
            nreject = 0)

address system 'rm -f' sq(out) sq(rejects)
call lineout out, 'metric' || tab || 'actual' || tab || 'target'
call lineout out, 'VO' || tab || count.VO || tab || target.VO
call lineout out, 'LEAN' || tab || count.LEAN || tab || target.LEAN
call lineout out, 'LEAN16' || tab || count.LEAN16 || tab || target.LEAN16
call lineout out, 'EXEC' || tab || execactual || tab || 946
call lineout out, 'RESIDUAL' || tab || count.RESIDUAL || tab || target.RESIDUAL
call lineout out, 'rows_read' || tab || nread || tab || 'NA'
call lineout out, 'rows_accepted' || tab || naccept || tab || 'NA'
call lineout out, 'rows_rejected' || tab || nreject || tab || 0
if complete then rec = 'COMPLETE'; else rec = 'INCOMPLETE'
call lineout out, 'reconciliation' || tab || rec || tab || 'COMPLETE'
call lineout out

call lineout rejects, 'file' || tab || 'line' || tab || 'reason' || tab || 'raw'
do i = 1 to rej.0
  call lineout rejects, rej.i
end
call lineout rejects

if cobolout \= '' then do
  address system 'rm -f' sq(cobolout)
  do i = 1 to cob.0
    call lineout cobolout, cob.i
  end
  call lineout cobolout
end

say 'VO=' || count.VO || '/' || target.VO || ' LEAN=' || count.LEAN || '/' || target.LEAN || ,
    ' LEAN16=' || count.LEAN16 || '/' || target.LEAN16 || ' EXEC=' || execactual || '/946' || ,
    ' RESIDUAL=' || count.RESIDUAL || '/' || target.RESIDUAL
say 'ROWS_READ=' || nread || ' ACCEPTED=' || naccept || ' REJECTED=' || nreject
say 'RECONCILIATION=' || rec
say 'SUMMARY=' || out || ' REJECTS=' || rejects
if nreject > 0 then exit 6
if \complete & \allowpartial then exit 3
exit 0

validate: procedure expose tab
  parse arg line
  /* exactly 6 tab-separated fields, none of first five empty */
  fields = 1
  do i = 1 to length(line)
    if substr(line, i, 1) == tab then fields = fields + 1
  end
  if fields \= 6 then return 'FIELD_COUNT_' || fields
  parse var line rid (tab) cat (tab) spath (tab) ssha (tab) status (tab) detail
  if rid='' | cat='' | spath='' | ssha='' | status='' then return 'EMPTY_FIELD'
  do i = 1 to length(rid)
    if pos(substr(rid,i,1), 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789._-') = 0 then
      return 'BAD_RECORD_ID'
  end
  if cat \= 'VO' & cat \= 'LEAN' & cat \= 'LEAN16' & cat \= 'RESIDUAL' then
    return 'BAD_CATEGORY'
  if cat = 'RESIDUAL' then do
    if status \= 'OPEN' then return 'BAD_STATUS_FOR_RESIDUAL'
    if ssha \= 'NONE' & \is_sha(ssha) then return 'BAD_SHA256'
  end
  else do
    if status \= 'CREDITED' then return 'BAD_STATUS_FOR_CREDITED'
    if \is_sha(ssha) then return 'BAD_SHA256'
  end
  return ''

is_sha: procedure
  parse arg s
  if length(s) \= 64 then return 0
  do i = 1 to 64
    if pos(substr(s,i,1), '0123456789abcdef') = 0 then return 0
  end
  return 1

add_reject: procedure expose rej. nreject tab
  parse arg file, lineno, reason, raw
  nreject = nreject + 1
  n = rej.0 + 1
  rej.n = file || tab || lineno || tab || reason || tab || raw
  rej.0 = n
  return

sq: procedure
  parse arg s
  o = "'"
  do i = 1 to length(s)
    c = substr(s, i, 1)
    if c = "'" then o = o || "'\''"
    else o = o || c
  end
  return o || "'"

parse_opts: procedure expose out rejects cobolout allowpartial inputs
  parse arg a
  i = 1; n = words(a)
  do while i <= n
    tok = word(a, i)
    select
      when tok = '--allow-partial' then do; allowpartial = 1; i = i + 1; end
      when tok = '--out' then do; i = i + 1; out = word(a, i); i = i + 1; end
      when tok = '--rejects' then do; i = i + 1; rejects = word(a, i); i = i + 1; end
      when tok = '--cobol-out' then do; i = i + 1; cobolout = word(a, i); i = i + 1; end
      when left(tok, 2) = '--' then do; say 'UNKNOWN_OPTION=' || tok; exit 2; end
      otherwise do
        if inputs = '' then inputs = tok; else inputs = inputs tok
        i = i + 1
      end
    end
  end
  return
