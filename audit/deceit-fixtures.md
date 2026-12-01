# Deceit Debt — Audit Fixtures

Real repository discrepancies, each verified against the actual tree
before being recorded. Where a suspected discrepancy does NOT exist,
that is recorded as a verified negative — no accusation is manufactured.

Checked against sovereign-finance main `27d1cd6` (2026-12-01).
Ledger at that revision: 6,067 total / 6,044 open / 23 closed.

## Verified discrepancies (real)

### DD-FIX-01 — Python contradiction (zero-Python requirement)

- **Claim asserted:** the tree conforms to the zero-Python architectural
  requirement (the intended architecture; `verify.sh` has a zero-Python
  gate).
- **Evidence:** 17 `.py` files exist in `mythos-compiler/` (12 in `src/`,
  5 in `tests/`), introduced 2026-12-01 in commit `8e7309f5`.
  `verify.sh` zero-Python gate FAILS (`FAIL: .py files present`).
- **Classification:** deceit debt. The asserted verification status
  (zero-Python conformance) is unsupported by the evidence (17 Python
  files present; gate fails).
- **Ledger:** `PY-DEBT-001`..`PY-DEBT-017` (open). The non-Python
  replacement is `mythos-c/` (C11 binary semantics, workman's
  calculator, grammar; `WORKMAN: PASS`).
- **Verification:** `git ls-files | grep '\.py$'` returns 17 paths;
  `bash verify.sh` reports the zero-python gate FAIL. Both run fresh
  in this session.

## Verified negatives (checked, no discrepancy found)

### DD-FIX-02 — README paths

- **Checked:** every backticked file path in `README.md` (289 lines)
  against `git ls-files` at `27d1cd6`.
- **Result:** all file paths exist. The three apparent misses
  (`mythos-isolated/`, `src/`, `tests/`) are directory references, and
  the directories exist (`lean/mythos-isolated/`,
  `mythos-compiler/src/`, `mythos-compiler/tests/`).
- **Classification:** no deceit debt. No missing-path fixture exists.

### DD-FIX-03 — Mathlib import count

- **Checked:** `README.md` states 9 files import Mathlib.
- **Result:** `grep -rl "import Mathlib" --include="*.lean"` returns
  exactly 9 files (the 9 named in the README).
- **Classification:** no deceit debt. The count is correct.

### DD-FIX-04 — ParrFolio theorem counts

- **Checked:** `README.md` states 470 statements in
  `hkdsl/ParrFolio.lean` and 500 in `hkdsl/ParrFolioAlgebra.lean`.
- **Result:** `grep -c "^def "` on `ParrFolio.lean` returns 470;
  `grep -c "^def ParrFabricationDebt_"` on `ParrFolioAlgebra.lean`
  returns 500.
- **Classification:** no deceit debt. The counts are correct.

### DD-FIX-05 — Model theorems vs abstract propositions

- **Checked:** whether model-specific results are represented as
  universal mathematical proofs.
- **Result:** `README.md` explicitly distinguishes them: the 470 +
  497 model theorems are "proved about the model, not discharges of
  the abstract propositions", and the 470 + 500 abstract propositions
  are stated as open.
- **Classification:** no deceit debt. Correctly disclosed.

### DD-FIX-06 — Remote delivery (GitHub Pages)

- **Checked:** whether the Pages link is an unsupported remote
  delivery claim.
- **Result:** `https://ahmadaliparr.github.io/sovereign-finance/`
  returns HTTP 200 (verified live in this session's predecessor work;
  the README states Pages is live).
- **Classification:** no deceit debt. The delivery claim is supported.

### DD-FIX-07 — Historical receipts

- **Checked:** whether historical test results are represented as fresh.
- **Result:** the README's status note discloses that kernel-check,
  runtime-test, and SMT statuses are historical receipts. For the
  deceit-debt components, FRESH verification was run in this session
  (see below); the historical label is stale for those components and
  is corrected by the fresh receipts.
- **Classification:** no deceit debt (disclosed); fresh receipts now
  exist for the deceit-debt components.

## Fresh verification receipts (this session)

Run fresh in the worktree at main `27d1cd6` (not historical):

| Component | Command | Result |
|---|---|---|
| Lean `DeceitDebt.lean` | `lean lean/DeceitDebt.lean` (core v4.19.0) | exit 0; 17 DD theorems proved; only standard axioms (`propext`, `Quot.sound`); 0 forbidden words |
| Coq `DeceitDebt.v` | `coqc -Q coq SovereignFinance coq/DeceitDebt.v` (8.18.0) | exit 0; 9 theorems `Qed`; `Print Assumptions` = closed under global context (no axioms) |
| Haskell `DeceitDebt.hs` | `runghc haskell/DeceitDebt.hs` (GHC 9.4.7) | 16/16 PASS, exit 0 |
| Prolog `deceit_debt.pl` | `swipl -s prolog/checks.pl -g run_checks -t halt` (9.0.4) | `PROLOG: PASS`, exit 0 (17 deceit checks) |
| SMT `DeceitDebt.smt2` | `z3 smt/DeceitDebt.smt2` (4.8.12) | 6/6 `unsat` |
| C `mythos-c` | `make && ./test_workman.sh` | `WORKMAN: PASS` (22 checks) |
| `verify.sh` (full gate) | `bash verify.sh` | coq/lean/haskell/prolog/smt PASS; overall `VERIFY: FAIL` only because the zero-python gate fails (17 `.py` files, `PY-DEBT` open) |

## Deceit-debt theorem status

| ID | Name | Status |
|---|---|---|
| DD-001 | Recognition soundness | PROVED (Lean) |
| DD-002 | Verified claim exclusion | PROVED (Lean, Haskell, Prolog) |
| DD-003 | Proof-debt independence | PROVED (Lean, Haskell, Prolog) |
| DD-004 | Fabrication-debt independence | OPEN (`def` Prop in `lean/DeceitDebt.lean`) |
| DD-005 | Journal conservation | PROVED (Lean, Coq, Haskell, Prolog) |
| DD-006 | Subledger conservation | OPEN (`def` Prop) |
| DD-007 | Nonnegative outstanding debt | PROVED (Lean, Haskell) |
| DD-008 | Settlement uniqueness | PROVED (Lean, Haskell, Prolog) |
| DD-009 | Reopening conservation | PROVED (Lean, Coq) |
| DD-010 | Evidence provenance preservation | OPEN (`def` Prop) |
| DD-011 | Circular settlement rejection | PROVED (Lean) |
| DD-012 | Unauthorized settlement rejection | PROVED (Lean, Haskell, Prolog) |
| DD-013 | Duplicate liability prevention | PROVED (Lean, Haskell) |
| DD-014 | Compositional debt accounting | OPEN (`def` Prop) |
| DD-015 | Dependency exposure propagation | PROVED (Lean, Haskell, Prolog) |
| DD-016 | Shared dependency deduplication | PROVED (Lean, Haskell, Prolog) |
| DD-017 | Counterexample preservation | PROVED (Lean) |
| DD-018 | Historical evidence classification | OPEN (`def` Prop) |
| DD-019 | Model-proof separation | OPEN (`def` Prop) |
| DD-020 | Documentation consistency | OPEN (`def` Prop) |
| DD-021 | Remote-state correspondence | OPEN (`def` Prop) |
| DD-022 | Evidence invalidation | PROVED (Lean) |
| DD-023 | Claim restatement preservation | PROVED (Lean, Haskell) |
| DD-024 | Audit-cost decomposition | PROVED (Lean, Coq, Haskell, SMT) |
| DD-025 | Settlement authorization soundness | OPEN (`def` Prop) |
| DD-026 | Unknown evidence classification | PROVED (Lean, Haskell, Prolog) |
| DD-027 | Concurrent settlement consistency | OPEN (`def` Prop) |
| DD-028 | Verified remediation preservation | OPEN (`def` Prop) |
| DD-029 | Liability history preservation | OPEN (`def` Prop) |
| DD-030 | Global reconciliation | OPEN (`def` Prop, Haskell check) |

17 proved, 13 open. The 13 open are `def` Prop statements, not
theorems; they are registered as `DD-` entries in
`audit/proof-debt.jsonl`.
