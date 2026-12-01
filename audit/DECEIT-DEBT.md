# Deceit Debt

Deceit Debt is the discrepancy between asserted verification status and
independently established evidence:

```
DeceitDebt(c) := ClaimedVerified(c) ∧ ¬EvidenceVerified(c)
```

It is an **independent liability class** from proof debt. An unresolved
obligation is proof debt. An unresolved obligation falsely represented
as resolved introduces deceit debt. The two are accounted separately:
settling one never settles the other. A single claim may generate
multiple distinct liabilities across the ten classes.

## Liability classes

| Class | Origin |
|---|---|
| Technical debt | Deferred engineering obligation |
| Proof debt | Unresolved mathematical proposition |
| Fabrication debt | Invented evidence or derivation |
| Deceit debt | Unsupported representation of verification status |
| Provenance debt | Missing or broken evidence lineage |
| Specification debt | Undefined mathematical requirements |
| Reconciliation debt | Inconsistent accounting records |
| Verification debt | Unperformed required verification |
| Dependency debt | Unresolved prerequisite obligations |
| Attestation debt | Unsupported substitution of testimony for proof |

No claim is reduced to a single Boolean. Verified absence of adequate
evidence (`unsupported`) is distinguished from evidence whose status is
currently unknown (`unknown`).

## Conservation

Every recognized deceit liability generates a balanced journal entry.
The ledger conserves:

```
D_opened = D_settled + D_outstanding
D_closing = D_opening + D_new + D_reopened − D_settled
```

Entries are never erased; settlement changes status only. The
remediation cost decomposes over exact rationals:

```
C_remediation = C_audit + C_correct + C_reverify + C_reconcile
```

No monetary costs or benchmark measurements are manufactured. All
valuations are exact rationals from supplied measurements or explicit
model parameters.

## Files

| File | Language | Contents |
|---|---|---|
| `lean/DeceitDebt.lean` | Lean 4 (core, no Mathlib) | Constructive carriers, the deceit predicate, the ten classes, the ledger, dependency exposure, the DD-001..DD-030 catalog. 17 theorems proved, 13 open `def` Props. |
| `coq/DeceitDebt.v` | Coq 8.18.0 | Exact-`Q` double-entry accounting, journal balance, conservation (open/settle/reopen), subledger balance, cost decomposition. 9 theorems, all `Qed`, closed under the global context. |
| `haskell/DeceitDebt.hs` | Haskell (GHC 9.4.7) | Executable model: claim ingestion, liability reconciliation, conservation checks. 16/16 PASS. |
| `prolog/deceit_debt.pl` | SWI-Prolog 9.0.4 | Relational classification, dependency reasoning, unsupported-status detection. Integrated into `prolog/checks.pl` (17 deceit checks). |
| `smt/DeceitDebt.smt2` | SMT-LIB 2 (QF_LRA) | Bounded consistency: conservation under open/settle/reopen, cost decomposition. 6/6 `unsat` (Z3 4.8.12). |
| `audit/deceit-fixtures.md` | Markdown | Real audit fixtures: the verified Python contradiction (DD-FIX-01) and six verified negatives (no discrepancy found). Fresh verification receipts. |

## Theorem catalog (DD-001..DD-030)

17 proved, 13 open. The proved theorems are kernel-checked in
`lean/DeceitDebt.lean` (only standard axioms `propext`,
`Quot.sound`; several depend on no axioms) and, where applicable,
mirrored in Coq, Haskell, Prolog, and SMT. The 13 open are `def` Prop
statements, not theorems; they are registered as `DD-` entries in
`audit/proof-debt.jsonl`. See `audit/deceit-fixtures.md` for the
per-theorem status table.

## Settlement policy

Deceit Debt settles only when: (1) the original unsupported assertion
is identified; (2) its provenance is preserved; (3) the assertion is
corrected or withdrawn; (4) affected dependencies are reconciled; (5)
required verification is independently completed or the claim is
accurately reclassified; (6) the settlement journal balances; (7) the
remediation evidence is recorded. Correcting a misleading claim does
not automatically discharge the original proof debt. The historical
record is preserved; no entry is erased because its README or source
declaration was deleted.

## Verification

```bash
lean lean/DeceitDebt.lean
coqc -Q coq SovereignFinance coq/DeceitDebt.v
runghc haskell/DeceitDebt.hs
swipl -s prolog/checks.pl -g run_checks -t halt
z3 smt/DeceitDebt.smt2
bash verify.sh   # full gate (currently FAILS only on the zero-Python gate)
```

No `sorry`, no `admit`, no `Admitted`, no custom axioms. An obligation
closes only by a kernel-checked proof with zero sorry and clean
`#print axioms` / `Print Assumptions`. Genuine gaps are registered as
open debt, never closed by attestation.

**No evidence. No settlement. Evidence or silence.**
