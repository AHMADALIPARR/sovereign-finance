# Claims register — confirmed vs unsupported/contradicted

Established by OPERATION FRACTURE's partial run (suspended mid-flight) and
the freeze-time re-runs. Each claim is marked with what supports or
contradicts it. Nothing here is asserted beyond the cited record.

## Confirmed by independent re-execution

- **173 module checks** — CONFIRMED. The instrumented audit copy
  (fracture/audit_src, T::check logging) ran the selftest independently of
  the production binary: 173 invocations logged, 173 PASS, 0 FAIL; the
  regenerated receipt was byte-identical to the stored production receipt.
  Check names: fracture/check-log.txt (127 distinct names).
- **5 fixtures PASS** — CONFIRMED by the same re-run, and the fixture
  expected outputs were hand-verified (arith 14/3/1/1, arrays 10/4/3/30/30,
  functions 42/7/6) against the fixture sources.
- **38 Coq theorems written** — CONFIRMED by independent grep
  (HermeticBool 14, HermeticArith 11, HermeticStack 8, HermeticEvidence 5).
  Kernel verification: 0 (coqc missing). Status UNCHECKED, as recorded.
- **59 receipts / 53 events / 33 debt entries / 14 FCD findings** — counts
  CONFIRMED by independent recount (wc, jq). Ledger JSONL parses under jq.
- **Both checksum manifests** — STALE at freeze, precisely measured:
  `sha256sum -c receipts/SHA256SUMS` gives 50 OK / 3 FAILED. The three
  failures are exactly the files changed after the last regeneration:
  src/hw.hpp and src/pmachine.hpp (the ALOAD/ASTORE fix) and
  ledger/UNIFIED-DEBT.jsonl (the BLACKBOX-001 append). The manifests were
  current at last regeneration (53/53 OK); they are not current at freeze.
  The current-state attestation at freeze is INVENTORY.sha256 in this
  archive (104 files, 104/104 verified).
- **SHA-256 implementation** — CONFIRMED against published test vectors
  (empty, "abc", 56-byte, million-a) in the selftest and re-verified by the
  fracture negative suite (N52, N53).
- **Negative suite** — 68/68 PASS at freeze-time re-run
  (blackbox/fracture/negative-tests-output.txt). Includes the F* transpose
  index-map brute-force check (N58) and the hand-computed fixture values.

## Contradicted / defects found (corrected before suspension)

- **FRACTURE-001 — ALOAD/ASTORE forged-length out-of-bounds access.**
  CONTRADICTED the "fail-closed" claim for the P-machine: a hand-crafted
  program storing INT64_MAX as an array length cell, then ALOAD index 5000,
  read cell 5101 (past the 4096-cell memory) and returned 0 with ok=true;
  ASTORE wrote past the memory with ok=true. Reproduced in isolation
  (fracture/negative/aload_oob_probe.cpp, pre-fix output). The identical
  defect existed in PCore (src/hw.hpp) — which is why the PCore-vs-reference
  agreement tests could not catch it (FAD-011: oracle derived from the
  implementation under evaluation; both implementations shared the defect).
  CORRECTED before suspension: both sites now bound-check the computed cell
  (base+1+idx < kMemSize); originals preserved in fracture/originals/;
  probe now fails closed with BadAddress; regression still 173/5;
  negative suite still 68/68. The correction is preserved; its
  classification is FROZEN pending independent review like everything else.

## Unsupported / limited claims (registered, not hidden)

- **FAD-011 (partial) — PCore agreement tests are differential
  self-consistency, not independent verification.** The three agreement
  checks compare two implementations of the same specification written by
  the same author. Demonstrated by FRACTURE-001: both shared the defect and
  both agreed. The agreement checks still have value as differential tests;
  they do not establish correctness against an independent spec.
- **EVIDENCE.log staleness — 7 of 59 receipts are stale by size.**
  grammar.hpp, main.cpp, HermeticArray.fst, fst/STATUS, and
  UNIFIED-DEBT.jsonl (3 recordings) changed after their receipts were
  recorded. The log is append-only history, not a current-state attestation.
  The current-state attestation at freeze is INVENTORY.sha256.
- **Duplicate receipts** — UNIFIED-DEBT.jsonl recorded 4 times, six headers
  twice. Redundant, not contradictory (identical hash for identical size in
  every duplicate except selftest-receipt.txt, whose two recordings have
  the same size 140 but different hashes because the receipt content
  changed between runs — historical, explained).
- **No self-references** — EVIDENCE.log does not record itself; SHA256SUMS
  does not list itself. Checked, clean.
- **No `Admitted.` / `Axiom` / `Abort.` / `sorry` tokens** in any Coq, F*,
  EasyCrypt or ATS file (the words appear only in comments stating "No
  Admitted. No axioms." and in the identifier `prune_admitted`). The
  "no Admitted, no axioms" text claim holds; kernel verification is still 0.
- **ENKI advisory** — UNSUPPORTED: no advisory text was ever produced.
  Both attempts failed and are recorded as failures.
- **Cory P-machine, I4, NaNd Sharp grammar, AES.TerminalResult** — OPEN
  liabilities, unchanged. No recovery claimed.
- **Invalid proof terms** — NOT TESTABLE. No native proof checker exists
  (construction suspended); the 38 Coq theorems have no native checker to
  test invalid terms against. Recorded as residual debt, not as a pass.
- **Mutation testing** — NOT RUN. Suspended before any mutant was built.
  The suite's ability to detect introduced defects is UNESTABLISHED. No
  mutation claim is made.
