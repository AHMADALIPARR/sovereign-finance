# Frozen classifications (BLACK BOX §4)

Historical results are preserved without alteration. The following
classifications are FROZEN — they are not asserted as verified, and they are
not deleted. An independent forensic review must re-establish each one.

## Frozen: CLOSED ledger entries

- IMPL-GRAMMAR-001 — "Grammar-level functions implemented in v2", status
  CLOSED. Evidence cited: selftest 173 module checks + 5 fixtures PASS.
  The supporting runs are preserved (receipts/selftest-receipt.txt,
  fracture/check-log.txt, fracture/audit-selftest-stdout.txt, and the
  negative-suite re-run at freeze). FROZEN pending review.
- IMPL-FST-001 — "F* transpose IMPLEMENTED via Seq.init index map", status
  CLOSED. Evidence cited: transpose body present in fst/HermeticArray.fst
  (verified by inspection at freeze: lines 37–39) and the fracture
  brute-force check N58 (F* index map vs reference, r,c in 1..6, PASS).
  Kernel verification remains open (fstar unavailable). FROZEN pending review.

## Frozen: verdicts

- The §20 final report's "verdict: PASS" for the selftest (173/5) is a
  historical record of local runs. It is preserved as-is and FROZEN — not
  re-asserted here as a verified completion.
- The Octree Space edit completion (builder handoff, 21:40 PST) is preserved
  as a handoff record only. The Space's live state was not independently
  re-verified by this chat. FROZEN.

## Revoked: unsupported completion verdicts

- No completion verdict in this workspace claimed Codespace execution, remote
  implementation, or kernel verification of the formal specifications. None
  exists to revoke beyond the freezes above.
- OPERATION FRACTURE's terminal report (six JSONL deliverables) was NOT
  delivered — the operation was suspended mid-flight. No fracture completion
  is claimed. The partial fracture results in this archive are evidence of
  work performed, not a completed audit.

## Preserved without alteration

- ledger/UNIFIED-DEBT.jsonl (34 entries after the BLACKBOX-001 append — the
  append is a new record, not an alteration of any historical entry),
  ledger/FCD-LEDGER.jsonl (14 findings), ledger/CONSTRUCTION-EVENTS.jsonl
  (53 events), receipts/EVIDENCE.log (59 receipts, 7 stale by size —
  see CLAIMS-REGISTER.md), receipts/SHA256SUMS, receipts/SHA3-512SUMS,
  receipts/selftest-receipt.txt, all sources, all fixtures, all fracture work.
