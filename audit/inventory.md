# Inventory — sovereign-finance

61 files, 8,627 lines total (7,966 excluding the 661-line LICENSE).
Generated from the tree on disk; statuses match `audit/proof-debt.jsonl`.

## Root

| File | Lines | Contents | Status |
|---|---|---|---|
| LICENSE | 661 | Full canonical AGPLv3 text, sha256 `8486a10c…07ef` | — |
| README.md | 171 | Order of work, representations, KCL bound, verify | — |
| Makefile | 34 | verify/coq/lean/haskell/prolog/smt/clean targets | — |
| verify.sh | 60 | Zero-Python + sorry/admit gates, Coq, Lean, Haskell, Prolog, Z3 | PASS, exit 0 |
| lean-toolchain | 1 | `leanprover/lean4:v4.19.0` | — |

## k/ — KCL (ngn/k) semantics, not executed on this host

| File | Lines | Contents | Status |
|---|---|---|---|
| k/binary.k | 370 | Layer 0: canonical big-endian binary contract (KSB+), byte-identical as dropped, sha256 `fcdac80a…ee0` | Dropped file, unheaded |
| k/money.k | 34 | Exact Q as `(num;den)`: gcd norm, qmk/qadd/qsub/qneg/qmul/qeq/qle/qsum | Spec, not executed |
| k/ledger.k | 18 | transfer, esum, balanced, post, settle fold | Spec, not executed |
| k/holographic.k | 38 | subtotal, holo, qflag, opened/settled/outstanding, debtcheck, Reimann seed 13 | Spec, not executed |

## coq/ — Coq 8.18.0

| File | Lines | Contents | Status |
|---|---|---|---|
| coq/LedgerConservation.v | 66 | transfer Z (verbatim as given) + Q; conservation, no-overdraft | 4 theorems, closed |
| coq/DoubleEntry.v | 48 | qsum, balanced, qsum_app, ledger_conservation | 3 theorems/lemmas, closed |
| coq/HolographicLedger.v | 344 | debt_conservation, holographic_subledger, Reimann seed 13/6/7 + HK-DSL sub-ledger 17/17/0 + SF-024 1/1/0 + SF-025 42/12/30 + SF-026 76/68/8 | 19 theorems/lemmas, closed |
| coq/Settlement.v | 96 | settle_step, settle_batch (Z), batch conservation | 6 theorems/lemmas, closed |
| coq/RoundingBounds.v | 154 | Q exactness: add/sub cancel, mul/div cancel, zero transfer error | 14 theorems/lemmas, closed |
| coq/NoArbitrage.v | 41 | fx_roundtrip, fx_no_profit, put_call_parity identity | 3 theorems, closed |
| coq/CompoundInterest.v | 142 | compound recurrence and closed form | 13 theorems/lemmas, closed |
| coq/NetPresentValue.v | 114 | net present value, finite discounted sums | 10 theorems/lemmas, closed |
| coq/BondPricing.v | 173 | coupon-bond pricing, zero-rate boundary | 8 theorems/lemmas, closed |
| coq/PutCallParity.v | 147 | discounted put-call parity | 8 theorems/lemmas, closed |
| coq/PortfolioVariance.v | 635 | covariance expansion, portfolio variance | 38 theorems/lemmas, closed |
| coq/KellyCriterion.v | 686 | Kelly objective, concavity, optimum, boundaries | 19 theorems/lemmas, closed (R part on 4 standard Coq.Reals axioms) |

## lean/ — Lean v4.19.0, core only

| File | Lines | Contents | Status |
|---|---|---|---|
| lean/Transfer.lean | 17 | transfer over Int, conservation + no-overdraft | 2 theorems, closed, exit 0 |
| lean/HKDSL.lean | 382 | HK-DSL T1–T8, validity, NAND kernel, trust seal; core Lean only | 17 theorems + 1 helper, closed, exit 0 |
| lean/SF024.lean | 26 | T7 rational, cross-multiplied Nat form; core Lean only | 3 theorems, closed, exit 0 |
| lean/SF025.lean | 185 | QAL + ParrPapers provable fragments; core Lean only | 11 theorems + 1 helper, closed, exit 0 |
| lean/SF026.lean | 899 | Mythos + SnapKittyProofs + BooleE7GKN provable fragments; core Lean only | 62 theorems + 1 helper, closed, exit 0 |
| lean/BlackScholes.lean | 143 | Black-Scholes (other-chat work) | 5 theorems, open per proof-debt, not compiled by verify.sh |
| lean/ItoCalculus.lean | 479 | Ito calculus (other-chat work) | 26 theorems, open per proof-debt, not compiled by verify.sh |
| lean/Martingale.lean | 628 | Martingales (other-chat work) | 43 theorems, open per proof-debt, not compiled by verify.sh |
| lean/ConvexPortfolio.lean | 224 | Convex portfolios (other-chat work) | 14 theorems, open per proof-debt, not compiled by verify.sh |
| lean/RiskMeasures.lean | 405 | Risk measures (other-chat work) | 26 theorems, open per proof-debt, not compiled by verify.sh |

## haskell/ — GHC 9.4.7, Rational mirror

| File | Lines | Contents | Status |
|---|---|---|---|
| haskell/Currency.hs | 13 | Money = Rational, transfer | 19 checks PASS |
| haskell/Ledger.hs | 25 | Entry, Transaction, balanced, ledgerTotal | 19 checks PASS |
| haskell/Settlement.hs | 15 | settleStep, settleBatch | 19 checks PASS |
| haskell/Check.hs | 148 | 19 original checks + SF-023–SF-026 checks (T7, seals, QRA, FTS56, Mythos, SnapKitty) | PASS |
| haskell/HoloLedger.hs | 67 | Obligation, obligationTx, subledgerTotal, holographic, debt counts, Reimann seed 13 | 19 checks PASS |
| haskell/SFOperators.hs | 148 | HK-DSL operators: prime seals, QRA route, FTS56 I4, Grover, five-pass, worm, receipts | PASS |
| haskell/Contracts.hs | 4 | OPEN proof obligation only | Open |

## prolog/ — SWI-Prolog 9.0.4

| File | Lines | Contents | Status |
|---|---|---|---|
| prolog/snapkitty_proofs.pl | 200 | Email Prolog attestation, verbatim; 2 broken rules + false seal fact documented, not repaired | 28 checks PASS, 3 KNOWN-BROKEN |
| prolog/checks.pl | 98 | Check runner (qra, thermal window, receipts, roles, sedona primes) | PROLOG: PASS |

## smt/ — Z3 4.8.12, constraint checks only (not proofs)

| File | Lines | Contents | Status |
|---|---|---|---|
| smt/Solvency.smt2 | 22 | QF_LRA: transfer conservation + no-overdraft | unsat, unsat |
| smt/Exposure.smt2 | 15 | QF_NRA: FX round-trip returns start | unsat |

## audit/

| File | Lines | Contents | Status |
|---|---|---|---|
| audit/theorem-registry.jsonl | 160 | 160 proved theorems with checker + result | — |
| audit/assumptions.jsonl | 6 | 6 recorded assumptions | — |
| audit/proof-debt.jsonl | 26 | 17 closed, 9 open obligations | — |
| audit/inventory.md | 96 | This file | — |
| audit/license-check.md | 38 | License check record | — |
| audit/receipts/ | 13 files | JSON receipts sf-004, sf-006, sf-009–sf-014, sf-023–sf-026, qsum_app (single-line JSON) | — |

## Not in the tree

No `.py` files. No secrets. No build output (`.vo`, `.vok`, `.vos`, `.glob`, `.aux` removed after verify). Worktree, detached at origin/main d5d82be9; nothing pushed.
