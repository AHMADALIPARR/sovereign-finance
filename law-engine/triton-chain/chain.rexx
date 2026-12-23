/* SPDX-License-Identifier: AGPL-3.0-only */
/* chain.rexx — TRITON ChunkIR + SF Rational + CARTO governance +
   COBOL journal + Archivum.
   Fixed: JOURNAL_COMMIT and ARCHIVUM_CMD are INVOKED and gated on
   their real exit codes. The previous version only checked the
   variables were non-empty and printed CHAIN_COMPLETE without
   executing either command. Component availability is not execution.
   CARTO gate: no ledger commitment before authorization. The COBOL
   journal step runs only after carto.pl authorizes the action via
   deed_action_authorized(cobol_law_kernel, create_formation_record,
   trust_deed_active). A denied action blocks the chain.
   Env: TRITON_TEST SF_ORACLE CARTO_CMD JOURNAL_COMMIT WORKDIR ARCHIVUM_CMD */
parse arg mode .
triton=value('TRITON_TEST',,'ENVIRONMENT'); oracle=value('SF_ORACLE',,'ENVIRONMENT')
carto=value('CARTO_CMD',,'ENVIRONMENT')
cob=value('JOURNAL_COMMIT',,'ENVIRONMENT'); archiv=value('ARCHIVUM_CMD',,'ENVIRONMENT')
if triton='' then do; say 'BLOCK dep=triton NOT_EXECUTED'; exit 1; end
address system triton 'chain --exact --nocapture > /tmp/triton-chain.out 2>&1; echo $? >/tmp/triton-chain.rc'
rc=strip(linein('/tmp/triton-chain.rc')); body=''
do while lines('/tmp/triton-chain.out')>0; body=body||linein('/tmp/triton-chain.out'); end
if rc<>'0' | pos('FAMILIES scalar=18446744073709551617 vector=18446744073709551617',body)=0 then do
  say 'BLOCK dep=triton exit='rc; exit 1; end
say 'DEP_VERIFIED dep=triton_chunkir_scalar_vector exit=0'
address system "printf '18446744073709551615\n2\n' |" oracle '>/tmp/sf.out 2>&1; echo $? >/tmp/sf.rc'
rc=strip(linein('/tmp/sf.rc')); sf=strip(linein('/tmp/sf.out'))
if rc<>'0' | sf<>'18446744073709551617' then do; say 'BLOCK dep=sf_rational exit='rc' value='sf; exit 1; end
say 'DEP_VERIFIED dep=sf_rational value='sf
/* CARTO governance gate: no ledger commitment before authorization. */
if carto='' then do; say 'BLOCK dep=carto CARTO_CMD_unset NOT_EXECUTED'; exit 1; end
address system carto '> /tmp/carto.out 2>&1; echo $? >/tmp/carto.rc'
rc=strip(linein('/tmp/carto.rc')); cout=''
do while lines('/tmp/carto.out')>0; cout=cout||linein('/tmp/carto.out')||' '; end
if rc<>'0' | pos('CARTO_AUTHORIZED',cout)=0 then do
  say 'BLOCK dep=carto exit='rc' output='strip(cout); exit 1; end
say 'DEP_VERIFIED dep=carto_governance exit=0 output='strip(cout)
if cob='' then do; say 'BLOCK dep=cobol_journal NOT_EXECUTED'; exit 1; end
address system cob '> /tmp/cobol-journal.out 2>&1; echo $? >/tmp/cobol-journal.rc'
rc=strip(linein('/tmp/cobol-journal.rc')); jout=''
do while lines('/tmp/cobol-journal.out')>0; jout=jout||linein('/tmp/cobol-journal.out')||' '; end
if rc<>'0' | pos('POSTED',jout)=0 then do
  say 'BLOCK dep=cobol_journal exit='rc' output='strip(jout); exit 1; end
say 'DEP_VERIFIED dep=cobol_journal exit=0 output='strip(jout)
if archiv='' then do; say 'BLOCK dep=archivum ARCHIVUM_CMD_unset NOT_EXECUTED'; exit 1; end
address system archiv '> /tmp/archivum.out 2>&1; echo $? >/tmp/archivum.rc'
rc=strip(linein('/tmp/archivum.rc')); aout=''
do while lines('/tmp/archivum.out')>0; aout=aout||linein('/tmp/archivum.out')||' '; end
if rc<>'0' then do; say 'BLOCK dep=archivum exit='rc' output='strip(aout); exit 1; end
say 'DEP_VERIFIED dep=archivum exit=0 output='strip(aout)
say 'CHAIN_COMPLETE'; exit 0
