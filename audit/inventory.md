# Inventory — sovereign-finance

37 files, 1,787 lines total (1,126 excluding the 661-line LICENSE).
Generated from the tree on disk; statuses match `audit/proof-debt.jsonl`.

## Root

| File | Lines | Contents | Status |
|---|---|---|---|
| LICENSE | 661 | Full canonical AGPLv3 text, sha256 `8486a10c…07ef` | — |
| README.md | 52 | Order of work, representations, KCL bound, verify | — |
| Makefile | 26 | verify/coq/lean/haskell/smt/clean targets | — |
| verify.sh | 49 | Zero-Python + sorry/admit gates, Coq, Lean, Haskell, Z3 | PASS, exit 0 |
| lean-toolchain | 1 | `leanprover/lean4:v4.19.0` | — |

## k/ — KCL (ngn/k) semantics, not executed on this host

| File | Lines | Contents | Status |
|---|---|---|---|
| k/binary.k | 370 | Layer 0: canonical big-endian binary contract (KSB+), byte-identical as dropped, sha256 `fcdac80a…ee0` | Dropped file, unheaded |
| k/money.k | 34 | Exact Q as `(num;den)`: gcd norm, qmk/qadd/qsub/qneg/qmul/qeq/qle/qsum | Spec, not executed |
| k/ledger.k | 18 | transfer, esum, balanced, post, settle fold | Spec, not executed |

## coq/ — Coq 8.18.0

| File | Lines | Contents | Status |
|---|---|---|---|
| coq/LedgerConservation.v | 66 | transfer Z (verbatim as given) + Q; conservation, no-overdraft | 4 theorems, closed |
| coq/DoubleEntry.v | 47 | qsum, balanced, qsum_app, ledger_conservation | 2 theorems, closed |
| coq/Settlement.v | 30 | settle_step, settle_batch (Z), batch conservation | 1 theorem, closed |
| coq/RoundingBounds.v | 34 | Q exactness: add/sub cancel, mul/div cancel, zero transfer error | 4 theorems, closed |
| coq/NoArbitrage.v | 41 | fx_roundtrip, fx_no_profit, put_call_parity identity | 3 theorems, closed |
| coq/CompoundInterest.v | 4 | OPEN proof obligation only | Open |
| coq/NetPresentValue.v | 4 | OPEN proof obligation only | Open |
| coq/BondPricing.v | 4 | OPEN proof obligation only | Open |
| coq/PutCallParity.v | 6 | OPEN (model); bare identity is in NoArbitrage.v | Open |
| coq/PortfolioVariance.v | 4 | OPEN proof obligation only | Open |
| coq/KellyCriterion.v | 4 | OPEN proof obligation only | Open |

## lean/ — Lean v4.19.0, core only

| File | Lines | Contents | Status |
|---|---|---|---|
| lean/Transfer.lean | 17 | transfer over Int, conservation + no-overdraft | Closed, exit 0 |
| lean/BlackScholes.lean | 5 | OPEN proof obligation only | Open |
| lean/ItoCalculus.lean | 4 | OPEN proof obligation only | Open |
| lean/Martingale.lean | 4 | OPEN proof obligation only | Open |
| lean/ConvexPortfolio.lean | 4 | OPEN proof obligation only | Open |
| lean/RiskMeasures.lean | 4 | OPEN proof obligation only | Open |

## haskell/ — GHC 9.4.7, Rational mirror

| File | Lines | Contents | Status |
|---|---|---|---|
| haskell/Currency.hs | 13 | Money = Rational, transfer | 11 checks PASS |
| haskell/Ledger.hs | 25 | Entry, Transaction, balanced, ledgerTotal | 11 checks PASS |
| haskell/Settlement.hs | 15 | settleStep, settleBatch | 11 checks PASS |
| haskell/Check.hs | 39 | 11 executable checks (thirds, batch, FX, parity) | PASS |
| haskell/Contracts.hs | 4 | OPEN proof obligation only | Open |

## smt/ — Z3 4.8.12, constraint checks only (not proofs)

| File | Lines | Contents | Status |
|---|---|---|---|
| smt/Solvency.smt2 | 22 | QF_LRA: transfer conservation + no-overdraft | unsat, unsat |
| smt/Exposure.smt2 | 15 | QF_NRA: FX round-trip returns start | unsat |

## audit/

| File | Lines | Contents | Status |
|---|---|---|---|
| audit/theorem-registry.jsonl | 16 | 16 proved theorems with checker + result | — |
| audit/assumptions.jsonl | 6 | 6 recorded assumptions | — |
| audit/proof-debt.jsonl | 21 | 6 closed, 15 open obligations | — |
| audit/inventory.md | 80 | This file | — |
| audit/license-check.md | 38 | License check record | — |

## Not in the tree

No `.py` files. No secrets. No build output (`.vo`, `.glob`, `.aux` removed after verify). Not a git repo; nothing pushed.
