/* SPDX-License-Identifier: AGPL-3.0-only */
/* Independent debit/credit: debit = COBOL STATUS settled_total (native
   COBOL aggregation of SETTLED records); credit = REXX sum over the
   persisted CREDIT records themselves. Outstanding liabilities are
   separate obligation records, never folded into credit. No credit=debit. */
parse arg bridge .
if bridge='' then bridge='/tmp/qlam-bridge'
carto=value('CARTO_OUT',,'ENVIRONMENT'); triton=value('TRITON_OUT',,'ENVIRONMENT')
cobol=value('COBOL_OUT',,'ENVIRONMENT'); dat=value('COBOL_DAT',,'ENVIRONMENT')
if carto=''|triton=''|cobol=''|dat='' then do; say 'BLOCK runtime_outputs_unset NOT_EXECUTED'; exit 1; end
state=''; event=''; scalar=''; vector=''; debit=''; outstanding=''
l=linein(carto); parse var l 'before=' state ' event=' event ' arg=' .
do while lines(triton)>0; l=linein(triton); if pos('scalar=',l)>0 then parse var l . 'scalar=' scalar ' vector=' vector; end
do while lines(cobol)>0; l=linein(cobol)
  if pos('settled_total=',l)>0 then parse var l . 'settled_total=' debit ' outstanding_total=' outstanding .; end
debit=strip(debit,'L','+'); debit=strip(debit,'L','0'); if debit='' then debit='0'
outstanding=strip(outstanding,'L','+'); outstanding=strip(outstanding,'L','0')
if outstanding='' then outstanding='0'
credit=0; txlines=''; oblines=''
do while lines(dat)>0
  l=linein(dat)
  if left(l,6)='CREDIT' then do
    parse var l . payload
    parse var payload cid '|' . '|' . '|' unit '|' minor '|' status
    if strip(status)='SETTLED' then do
      credit=credit+minor
      txlines=txlines||'CREDIT' strip(unit) minor '1' || '0a'x
    end
    else oblines=oblines||'obligation outstanding' strip(cid) minor || '0a'x
  end
end
if state=''|scalar=''|debit='' then do; say 'BLOCK runtime_parse_failed'; exit 1; end
say 'runtime carto='state event 'triton='scalar vector,
  'cobol_settled_debit='debit 'records_credit='credit 'outstanding='outstanding
tmp='/tmp/qlam-bridge-input.txt'; call lineout tmp,,1
call lineout tmp,'QLAM-BRIDGE 1'
call lineout tmp,'carto' state event
call lineout tmp,'triton' scalar '1' vector '1'
call lineout tmp,'cobol SETTLED' debit '1' credit '1'
call lineout tmp,'tx'
do while txlines<>''
  parse var txlines ln '0a'x txlines; call lineout tmp,ln
end
call lineout tmp,'CREDIT TOTAL' (-credit) '1'
do while oblines<>''
  parse var oblines ln '0a'x oblines; call lineout tmp,ln
end
call lineout tmp
address system bridge tmp
say 'bridge_exit='rc; exit rc
