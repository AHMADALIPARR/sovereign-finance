/* SPDX-License-Identifier: AGPL-3.0-only */
/* REXX controls COBOL workspace; each phase is a fresh process,
   state recovered only from persisted records. */
parse arg wsfile .
if wsfile='' then do; say 'REJECT wsfile_arg_missing'; exit 1; end
call run 'INIT';   if rc<>0 then exit 1
call run 'STEP';   if rc<>0 then exit 1
call run 'STEP';   if rc<>0 then exit 1
say 'TERMINATE phase1 process_exit=0'
/* restart: new process, cursor must recover as 2 */
address system 'WS_FILE='wsfile' ./workspace STATUS'
if rc<>0 then exit 1
call run 'STEP';   if rc<>0 then exit 1
address system 'WS_FILE='wsfile' ./workspace CREDIT VO889 889'
if rc=0 then do; say 'FAIL duplicate_credit_accepted'; exit 1; end
say 'duplicate_credit_rejected exit='rc
address system 'WS_FILE='wsfile' ./workspace CREDIT BIG1 1234567890123456789'
if rc=0 then do; say 'FAIL overflow_accepted'; exit 1; end
say 'overflow_rejected exit='rc
address system 'WS_FILE='wsfile' ./workspace STATUS'
exit rc
run:
  address system 'WS_FILE='wsfile' ./workspace' arg(1)
  return rc
