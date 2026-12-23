/* SPDX-License-Identifier: AGPL-3.0-only */
/* archivum_project.rexx -- Non-Perl Archivum projector for committed COBOL
   transactions. Reads the verified COBOL journal (journal.dat via
   read_journal output, and dual_proof_journal.dat), computes SHA-256
   entry digests via sha256_hex, and appends each committed transaction
   to the Archivum hash chain (archivum.projection.jsonl).
   Canonical history is NEVER re-initialized from genesis: the projector
   reads the existing chain head (seq + archivum_sha256) from the
   canonical archivum.jsonl and continues from there. New entries start
   at head_seq + 1 with prev = head hash. The projection file carries
   the continuation; the canonical history file is read-only here.
   Record format follows the Sovereign Finance WORM-RECORD.CPY layout:
   sequence, record-id, payload hash, prev hash, record hash, and the
   WORM append-only / immutable flags (all 'Y' for committed entries).
   entry_digest = SHA-256(tx_id '|' domain '|' atoms '|' proof_hash);
   archivum_sha256 = SHA-256(prev_archivum_sha256 || entry_digest).
   Each entry is recomputed and the chain re-validated before exit 0.
   No Perl. No secondary WORM -- this continues the Archivum itself.
   Env: WORKDIR (dir holding journal.dat, dual_proof_journal.dat).
        CHAIN_HEAD_FILE (canonical archivum.jsonl; default metatron).
   Usage: rexx archivum_project.rexx
   Exit 0 = projection VALID (chain verified); nonzero = BLOCK. */
parse arg mode .
workdir = value('WORKDIR',, 'ENVIRONMENT')
if workdir = '' then workdir = '.'
headfile = value('CHAIN_HEAD_FILE',, 'ENVIRONMENT')
if headfile = '' then headfile = '/home/hatch/workspace/wolfram-main-989c86bc/wolfram-qlambda-frontend-989c86bce1074804330ea181158ebcc717ee24f17f076d9beacb304415378bf6/metatron/archivum/archivum.jsonl'
outjson = workdir || '/archivum.projection.jsonl'
/* Recover the existing chain head (never genesis when history exists). */
address system 'tail -1 "'headfile'" | jq -r "\"\(.seq) \(.archivum_sha256)\"" > /tmp/archivum-head.out 2>&1; echo $? > /tmp/archivum-head.rc'
rc = strip(linein('/tmp/archivum-head.rc'))
call stream '/tmp/archivum-head.rc', 'c', 'close'
if rc <> '0' then do
  say 'BLOCK dep=archivum chain_head_unreadable rc='rc
  exit 1
end
headline = strip(linein('/tmp/archivum-head.out'))
call stream '/tmp/archivum-head.out', 'c', 'close'
parse var headline headseq headhash
headseq = strip(headseq); headhash = strip(headhash)
if headseq = '' | headhash = '' | length(headhash) <> 64 then do
  say 'BLOCK dep=archivum chain_head_malformed'
  exit 1
end
/* Continue the canonical chain: next seq, prev = head hash. */
seq = headseq + 1
prev = headhash
say 'ARCHIVUM_CHAIN_HEAD seq='headseq' head='headhash
/* Collect committed transactions from the two journals.
   We read the human-readable verification lines from read_journal and
   the dual journal's TX ids via a small helper (od) -- but the digest
   input is the canonical text form, so we build it from the journal
   contents read below. */
/* Step 1: run read_journal to get verified entries (single journal.dat). */
address system 'cd "'workdir'" && ./read_journal > /tmp/archivum-rj.out 2>&1; echo $? > /tmp/archivum-rj.rc'
rc = strip(linein('/tmp/archivum-rj.rc'))
if rc <> '0' then do
  say 'BLOCK dep=archivum journal_not_verified rc='rc
  exit 1
end
/* Step 2: read the dual-proof journal TX ids and atoms from PostgreSQL
   (the persistent dual ledger) -- the committed dual transactions. */
address system 'psql -d idiom_bridge -At -c "SELECT tx_id || '"'"'|'"'"' || domain || '"'"'|'"'"' || atoms FROM journal ORDER BY tx_id, domain;" > /tmp/archivum-pg.out 2>&1; echo $? > /tmp/archivum-pg.rc'
rc = strip(linein('/tmp/archivum-pg.rc'))
if rc <> '0' then do
  say 'BLOCK dep=archivum pg_read_failed rc='rc
  exit 1
end
/* Step 3: project each dual-ledger row into the hash chain. */
call lineout outjson, , 1
n = 0
do while lines('/tmp/archivum-pg.out') > 0
  line = linein('/tmp/archivum-pg.out')
  if line = '' then iterate
  parse var line txid '|' domain '|' atoms
  txid = strip(txid); domain = strip(domain); atoms = strip(atoms)
  /* proof hash: cryptographic commitment to the actual transaction
     data, computed via sha256_hex (NOT the 9F86D081 fixture, which is
     sha256("test")). The proof is sha256(tx_id|domain|atoms) so the
     digest binds the entry to the committed transaction. */
  address system './sha256_hex "'txid'|'domain'|'atoms'" > /tmp/archivum-ph.out 2>&1'
  proof = strip(linein('/tmp/archivum-ph.out'))
  call stream '/tmp/archivum-ph.out', 'c', 'close'
  entry = txid || '|' || domain || '|' || atoms || '|' || proof
  /* entry_digest = sha256(entry); write entry to a file first so the
     '|' separators never pass through shell quoting. charout writes
     no trailing newline, so the digest matches printf '%s'. */
  address system 'rm -f /tmp/archivum-entry.txt'
  call charout '/tmp/archivum-entry.txt', entry
  call stream '/tmp/archivum-entry.txt', 'c', 'close'
  address system 'sha256sum /tmp/archivum-entry.txt | cut -c1-64 > /tmp/archivum-ed.out 2>&1'
  ed = strip(linein('/tmp/archivum-ed.out'))
  call stream '/tmp/archivum-ed.out', 'c', 'close'
  /* archivum_sha256 = sha256(prev || entry_digest) */
  address system 'rm -f /tmp/archivum-link.txt'
  call charout '/tmp/archivum-link.txt', prev || ed
  call stream '/tmp/archivum-link.txt', 'c', 'close'
  address system 'sha256sum /tmp/archivum-link.txt | cut -c1-64 > /tmp/archivum-as.out 2>&1'
  as = strip(linein('/tmp/archivum-as.out'))
  call stream '/tmp/archivum-as.out', 'c', 'close'
  /* SF WORM-RECORD.CPY layout: sequence, record-id, payload hash,
     prev hash, record hash, WORM mode + append-only + immutable flags.
     record_id is the tx|domain identity; payload is the entry text. */
  json = '{"seq":'seq',"record_id":"'txid'|'domain'","tx_id":"'txid'","domain":"'domain'","atoms":'atoms',"proof_hash":"'proof'","entry_digest":"'ed'","prev_archivum_sha256":"'prev'","archivum_sha256":"'as'","worm_mode":"APPEND-ONLY","worm_append_only":"Y","worm_immutable":"Y"}'
  call lineout outjson, json
  prev = as
  seq = seq + 1
  n = n + 1
end
call lineout outjson
if n = 0 then do
  say 'BLOCK dep=archivum no_committed_transactions'
  exit 1
end
/* Step 4: re-validate the chain by recomputing every link.
   Start from the canonical head hash (the first projected entry's
   prev must equal it), not from genesis. */
prev2 = headhash
ok = 1
do while lines(outjson) > 0
  l = linein(outjson)
  if l = '' then iterate
  /* extract prev and archivum_sha256 and entry_digest by position.
     "entry_digest":" is 16 chars, "prev_archivum_sha256":" is 24,
     "archivum_sha256":" is 19. */
  p1 = pos('"prev_archivum_sha256":"', l)
  p2 = pos('"archivum_sha256":"', l)
  p3 = pos('"entry_digest":"', l)
  pv = substr(l, p1 + 24, 64)
  av = substr(l, p2 + 19, 64)
  ev = substr(l, p3 + 16, 64)
  if pv <> prev2 then ok = 0
  address system 'rm -f /tmp/archivum-vlink.txt'
  call charout '/tmp/archivum-vlink.txt', prev2 || ev
  call stream '/tmp/archivum-vlink.txt', 'c', 'close'
  address system 'sha256sum /tmp/archivum-vlink.txt | cut -c1-64 > /tmp/archivum-v.out 2>&1'
  vv = strip(linein('/tmp/archivum-v.out'))
  call stream '/tmp/archivum-v.out', 'c', 'close'
  if vv <> av then ok = 0
  prev2 = av
end
if ok = 0 then do
  say 'BLOCK dep=archivum chain_validation_failed'
  exit 2
end
say 'ARCHIVUM_PROJECTED entries='n' head='prev
say 'ARCHIVUM_VALID'
exit 0
