# Lean vs Mathlib comparison — Reimann-Operator

Commit: `8e80732b413d5f4068e723175a48ea5bc528afd8` (remote main, 2026-11-30).
Repo total: 81 files, 15,851 lines. Mathlib version in use: v4.34.0-rc1 (checked track).

Principle: the 1 percent build mathematical foundations independently
rather than inherit an established library's abstractions and
dependencies. The core-only track is foundation, built from Lean core —
not duplication to be eliminated by importing Mathlib.

## The split

| Track | Files | Lines | Mathlib? |
|---|---:|---:|---|
| Checked track + PrimeGas + APD64 (imports Mathlib) | 45 | 7,808 | Yes — builds ON Mathlib |
| Core-only (no Mathlib import) | 36 | 8,043 | No — Lean core only |

Over half the lines (8,043) deliberately avoid Mathlib. That is a design
choice (zero-dependency sovereign-finance track), and it is the point:
the foundations are built independently, not inherited.

## What Mathlib already has (and why the repo builds it independently)

### 1. Basic List.sum / filter lemmas — independently built foundation, ~160 lines, 3 files

`Martingale.lean` (10 names), `ItoCalculus.lean` (7), `ConvexPortfolio.lean` (2)
prove, by hand, for `List Int`:

- `sum_append_int`, `sum_map_add`, `sum_map_sub`, `sum_map_congr`,
  `sum_map_mul_left`, `sum_map_le`, `sum_flatten_int`, `sum_map_flatten`,
  `sum_const_zero`, `filter_false'`, `filter_true'`, `filter_sum_ie`,
  `filter_sum_mono`, `filter_and_false`

Mathlib has all of these in general form
(`List.sum_append`, `List.sum_map_add`, `Finset.sum_*`, `List.filter_*`,
`Mathlib.Algebra.BigOperators.*`). The repo's versions are special cases
for `List Int`, proved from Lean core because the files import nothing.
That is the foundation layer: the bottom of a stack the repo owns, not
a copy to delete.

### 2. General Chinese Remainder Theorem — in Mathlib, repo does NOT restate it

Mathlib: `Nat.chineseRemainder`, `Nat.chineseRemainderOfList`,
`ZMod.chineseRemainder` (`ZMod (m*n) ≃+* ZMod m × ZMod n`),
`Ideal.quotient_inf_ring_equiv_pi_quotient`.
The repo's Gate 4 `crt_fun_unique` is a specific functor/CRT application
for the Reimann operator, not the general theorem. The repo uses the
general CRT as a tool where it imports Mathlib; it does not restate it.

### 3. General martingale theory — in Mathlib, repo builds its own finite version

Mathlib: `MeasureTheory.Martingale`, `Supermartingale`, `Submartingale`,
`martingale_condexp`, Doob's a.e. and L1 convergence theorems
(merged, ~9,200 lines). The repo's `Martingale.lean` does not touch any of
this. It builds its own finite/discrete version from scratch:
`FinAlgebra`, `FinPartition`, `condNum`/`condDen` (integer
numerator/denominator conditional expectation over `Fin n`).
That is independent foundation-building: finite probability
infrastructure (partitions, conditional expectation, adaptedness) built
from Lean core, not inherited from Mathlib's `MeasureTheory`.

### 4. Ito calculus — NOT in Mathlib

Mathlib has no Ito integral and no Ito formula. The first machine-checked
Ito calculus (Coelho, June 2026, ~7,900 lines, separate `formal-mathfin`
project) is not part of Mathlib. The repo's `ItoCalculus.lean` is a
discrete/finite version (`stochInt`, `quadVar`, `discrete_ito_sq`,
`discrete_ito_isometry`) — original as a construction, built
independently, not the continuous L2 theory.

## What is NOT in Mathlib (original)

- **Parr-Folio Algebra** (`ParrFolio.lean` 903, `ParrFolioAlgebra.lean` 1,430):
  entirely Ahmad's custom algebra. No Mathlib counterpart.
- **Reimann operator / prime gas** (`PrimeGas/*`, 3,591 lines): original
  research. Mathlib has the Riemann zeta function, but not the Reimann
  operator, the redMap, or the prime-gas thermodynamics.
- **Sovereign finance** (`SF026.lean` 898, `RiskMeasures.lean` 405,
  `HKDSL.lean` 377, `Mythos.lean` 384, `QAL.lean` 630, `BlackScholes.lean` 143):
  Mathlib has no risk measures (VaR/CVaR), no Black-Scholes, no HKDSL.
  Original (core-only by design).
- **APD64 / Gate files, BooleE7GKN, ParrPapers, Vanish correspondence**:
  original.

## Verdict

The repo is NOT mostly Mathlib. The core-only track (8,043 lines) builds
its foundations independently — finite partitions, finite measures,
conditional expectation as integer ratios, the list lemmas underneath —
from Lean core, by design. The checked track (7,808 lines) does it the
other way: it imports Mathlib and builds on it. Both are deliberate.
Nothing here is a copy to delete by adding an import.

Sources: Mathlib docs `Mathlib.Probability.Martingale.Basic`
(`MeasureTheory.Martingale`, `martingale_condexp`); Doob convergence
paper (arXiv 2212.05578, ~9,200 lines merged into Mathlib);
Coelho Itô calculus (arXiv 2606.15089, ~7,900 lines, not in Mathlib);
Mathlib `ZMod.chineseRemainder`, `Nat.chineseRemainderOfList`.
