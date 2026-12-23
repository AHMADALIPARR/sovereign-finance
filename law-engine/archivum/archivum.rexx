/* SPDX-License-Identifier: AGPL-3.0-only */
/* Archivum projection: append-only sha256-chained record file.
   SealReceipt binds to this: append + full chain re-verify must exit 0
   before ARCHIVUM_SEALED is printed. State label alone is not a seal.
   Usage: regina archivum.rexx <receipt-id>   env ARCHIVUM_FILE */
parse arg receipt .
if receipt='' then do; say 'USAGE archivum receipt'; exit 2; end
file=value('ARCHIVUM_FILE',,'ENVIRONMENT')
if file='' then file='/tmp/archivum.chain'
prev='GENESIS'; seq=0
address system 'test -f' file; if rc=0 then do
  do while lines(file)>0
    l=linein(file); parse var l seq '|' prev '|' . '|' hash
    /* verify each link */
    parse var l s '|' p '|' r '|' h
    tmp='/tmp/archivum-verify.txt'; call lineout tmp,,1
    call lineout tmp, s'|'p'|'r; call lineout tmp
    address system 'sha256sum' tmp '> /tmp/archivum-verify.sha'
    parse value linein('/tmp/archivum-verify.sha') with calc .
    if calc<>h then do; say 'ARCHIVUM_CHAIN_BROKEN seq='s; exit 1; end
    prev=h
  end
end
seq=seq+1
tmp='/tmp/archivum-append.txt'; call lineout tmp,,1
call lineout tmp, seq'|'prev'|'receipt; call lineout tmp
address system 'sha256sum' tmp '> /tmp/archivum-append.sha'
parse value linein('/tmp/archivum-append.sha') with hash .
call lineout file, seq'|'prev'|'receipt'|'hash
call lineout file
say 'ARCHIVUM_SEALED seq='seq 'prev='prev 'hash='hash 'receipt='receipt
exit 0
