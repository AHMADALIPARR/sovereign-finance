# Sovereign Finance

**Managerial accounting as constructive mathematics, with every obligation accounted for as proof debt.**

[![License: AGPL v3 + Commercial](https://img.shields.io/badge/License-AGPL%20v3%20%2B%20Commercial-blue.svg)](LICENSE)
[![PR #8 merged](https://img.shields.io/badge/PR%20%238-HERMETIC--RELEASE--001%20merged-brightgreen)](https://github.com/AHMADALIPARR/sovereign-finance/pull/8)
[![GitHub Pages](https://img.shields.io/badge/Pages-live-brightgreen)](https://ahmadaliparr.github.io/sovereign-finance/)
[![Lean 4](https://img.shields.io/badge/Lean-4-purple.svg)](lean/)
[![Coq](https://img.shields.io/badge/Coq-8.18-orange.svg)](coq/)
[![Haskell](https://img.shields.io/badge/Haskell-GHC%209.4-5e5086.svg)](haskell/)
[![C11](https://img.shields.io/badge/C-C11-555.svg)](c/)
[![Cloq](https://img.shields.io/badge/Cloq-check__sound%20kernel--checked-brightgreen)](cloq/)

Live site: [https://ahmadaliparr.github.io/sovereign-finance/](https://ahmadaliparr.github.io/sovereign-finance/) — the Dylan Apple Workshop front end, served from the `gh-pages` branch.

Sovereign Finance is a financial computation system built on exact rational arithmetic, in which managerial accounting, constructive mathematics, and financial computation are the same activity: moving value between accounts under conservation laws, and accounting for every unproved claim as a debt in a ledger. The original research contribution is the **proof-debt calculus** — a number-free algebra (Parr-Folio) that treats fabrication, the defects of a proof, as typed obligations with a lifecycle, and a **holographic subledger** that conserves proof debt the way double-entry bookkeeping conserves money.


## Sovereign Finance

Managerial accounting records value moving between accounts. Constructive mathematics records evidence moving between propositions. Financial computation prices that movement. Proof-debt accounting records what is still owed: every statement asserted but not yet kernel-checked is an open obligation, and the ledger conserves it — debt is opened, settled, or refuted, never silently dropped.

One transfer operation, two ledgers. The transfer that moves money between two accounts is the operation that moves a proof obligation between two states, under the same conservation law. A transfer that creates value from nothing is an accounting error; a proof that closes a debt without a kernel check is the same error in another ledger. Both ledgers are implemented here, in the same languages, under the same verification gate (`verify.sh`).

Original work and ports, distinguished. The Parr-Folio algebra, the holographic ledger, the exact-rational financial mathematics, and the proof-debt lifecycle are original to this repository. Ports (quantabeta, devflow, assertica) are labeled as ports with their sources, and the ported mathematics is verified against its own specifications.

## Mathematical notation

This repository's math notation syntax. Display formulas use ` ```math ` blocks; inline formulas use `$...$`. Each formula maps to its Lean / Coq / Haskell notation and to the file that implements it. The notation is the contract: a formula and its implementation name the same object.

### Conservation and transfer

Transfer of `x` from account `a` to account `b`:

```math
\mathrm{transfer}(a, b, x) = (a - x,\ b + x)
```

Conservation — the total does not change:

```math
(a - x) + (b + x) = a + b
```

No overdraft — a transfer cannot take more than the source holds:

```math
x \le a \implies a - x \ge 0
```

| Formula | Lean / Coq / Haskell notation | Implementation |
|---|---|---|
| $\mathrm{transfer}(a, b, x) = (a - x, b + x)$ | `transfer a b x` | `coq/LedgerConservation.v`, `lean/Transfer.lean` |
| $(a - x) + (b + x) = a + b$ | `transfer_conservation`, `qtransfer_conservation` | `coq/LedgerConservation.v`, `lean/Transfer.lean` |
| $x \le a \implies a - x \ge 0$ | `transfer_no_overdraft`, `qtransfer_no_overdraft` | `coq/LedgerConservation.v`, `lean/Transfer.lean` |

### Double-entry and settlement

A transaction is balanced when its amounts sum to zero:

```math
\mathrm{balanced}(tx) \iff \sum tx = 0
```

A ledger of balanced transactions sums to zero:

```math
\sum_{tx \in L} \sum tx = 0
```

Settlement is a batch of steps, each conserving the total:

```math
\mathrm{settle\_batch}(s, xs) = \mathrm{foldl}\ \mathrm{settle\_step}\ s\ xs
```

Debt outstanding is debt opened minus debt settled:

```math
\mathrm{debt\_outstanding}(os) = \mathrm{debt\_opened}(os) - \mathrm{debt\_settled}(os)
```

| Formula | Lean / Coq / Haskell notation | Implementation |
|---|---|---|
| $\mathrm{balanced}(tx) \iff \sum tx = 0$ | `balanced tx`, `balanced_transfer` | `coq/DoubleEntry.v`, `haskell/Ledger.hs` |
| $\sum_{tx \in L} \sum tx = 0$ | `ledger_conservation`, `ledgerTotal` | `coq/DoubleEntry.v`, `haskell/Ledger.hs` |
| $\mathrm{settle\_batch}(s, xs) = \mathrm{foldl}\ \mathrm{settle\_step}\ s\ xs$ | `settle_batch_conservation`, `settleBatch` | `coq/Settlement.v`, `haskell/Settlement.hs` |
| $\mathrm{debt\_outstanding} = \mathrm{debt\_opened} - \mathrm{debt\_settled}$ | `debt_outstanding` | `coq/HolographicLedger.v`, `haskell/HoloLedger.hs` |

### Exactness and rounding

A rational transfer has zero rounding error:

```math
\mathrm{error}(\mathrm{transfer}_{\mathbb{Q}}) = 0
```

A floored-to-cents value carries a proved bound:

```math
\mathrm{cents\_floor}(q) \le q
```

| Formula | Lean / Coq notation | Implementation |
|---|---|---|
| $\mathrm{error}(\mathrm{transfer}_{\mathbb{Q}}) = 0$ | `q_transfer_zero_error` | `coq/RoundingBounds.v` |
| $\mathrm{cents\_floor}(q) \le q$ | `cents_floor`, `qfloor_le_q` | `coq/RoundingBounds.v` |

### Compound growth, discounting, and bonds

Compound interest over $\mathbb{Q}$:

```math
A(t) = P \cdot (1 + r)^t
```

Discount factor:

```math
\mathrm{npv\_discount}(r, t) = \frac{1}{(1 + r)^t}
```

Bond price:

```math
\mathrm{bond\_price}(r, C, F, n) = \sum_{t=1}^{n} \frac{C}{(1+r)^t} + \frac{F}{(1+r)^n}
```

| Formula | Coq notation | Implementation |
|---|---|---|
| $A(t) = P \cdot (1 + r)^t$ | `(1 + r)^t` | `coq/CompoundInterest.v` |
| $\mathrm{npv\_discount}(r, t) = \frac{1}{(1+r)^t}$ | `npv_discount r t` | `coq/NetPresentValue.v` |
| $\mathrm{bond\_price}(r, C, F, n)$ | `bond_price r C F n`, `coupon_sum_closed` | `coq/BondPricing.v` |

### Put-call parity and no-arbitrage

Discounted European put-call parity over $\mathbb{Q}$:

```math
C - P = S - K \cdot \mathrm{npv\_discount}(r, t)
```

An FX round-trip cannot profit from rounding:

```math
\mathrm{fx\_roundtrip} \le 0
```

| Formula | Coq notation | Implementation |
|---|---|---|
| $C - P = S - K \cdot \mathrm{npv\_discount}(r, t)$ | `put_call_parity`, `payoff_identity` | `coq/PutCallParity.v`, `coq/NoArbitrage.v` |
| $\mathrm{fx\_roundtrip} \le 0$ | `fx_roundtrip`, `fx_no_profit` | `coq/NoArbitrage.v` |

### Portfolio variance and Kelly

Portfolio variance as a finite-sum quadratic form:

```math
\mathrm{Var}(w) = \sum_{i,j} w_i w_j \, \mathrm{Cov}_{ij}
```

Kelly fraction:

```math
f^* = \frac{b \cdot p - q}{b}
```

| Formula | Coq notation | Implementation |
|---|---|---|
| $\mathrm{Var}(w) = \sum_{i,j} w_i w_j \, \mathrm{Cov}_{ij}$ | `fsum` quadratic form | `coq/PortfolioVariance.v` |
| $f^* = \frac{b \cdot p - q}{b}$ | `kelly_fraction b p q`, `kelly_fraction_nonpos` | `coq/KellyCriterion.v` |

### Parr-Folio algebra

A folio derivation is `CleanPaper` when it carries no fabrication debt:

```math
\mathrm{CleanPaper}(d) \iff \mathrm{debt}(d) = \emptyset
```

The defect predicates name the ways a claim fails to be grounded: `Fabricated`, `CircularReference`, `BrokenAuditTrail`, `AttestedWithoutProof`, `ClaimedClosedWithoutKernel`. The vocabulary is `quillStep`, `quillWeld`, `fibreJoin`, `sealStep`, `EmptyDebt`, `Debt`. See [hkdsl/ParrFolioAlgebra.lean](hkdsl/ParrFolioAlgebra.lean).

### Cloq backward-error bound

The Cloq checker accepts a candidate solution when the exact scaled residual satisfies the backward-error threshold $2^{-40}$:

```math
\lVert r \rVert_\infty \cdot 2^{40} \le D, \qquad D = \lVert M \rVert_\infty \lVert y \rVert_\infty + \lVert v \rVert_\infty \cdot S
```

where $S = 2^{1074}$, $M = S \cdot A$, $v = S \cdot b$, $y = S \cdot x$, and $r = v \cdot S - M \cdot y$. The threshold is $2^{-40} \approx 9.095 \times 10^{-13}$. The zero-denominator convention accepts only a zero residual.

| Formula | Coq notation | Implementation |
|---|---|---|
| $\lVert r \rVert_\infty \cdot 2^{40} \le D$ | `backward`, `backcheck` | `cloq/coq/Cloq.v` |
| $\mathrm{check}(req, res) = \mathrm{true} \implies \mathrm{certified}(req, res)$ | `check_sound` | `cloq/coq/Cloq.v` |

### Notation summary

| Symbol | Meaning | Where defined |
|---|---|---|
| $\mathbb{Q}$ | Exact rationals (no floats in financial mathematics) | `coq/`, `lean/`, `haskell/` |
| $\mathbb{Z}$ | Integers | `coq/LedgerConservation.v` |
| $\sum$ | Finite sum over a list | `coq/DoubleEntry.v`, `coq/PortfolioVariance.v` |
| $\mathrm{transfer}$ | Move `x` from `a` to `b` | `coq/LedgerConservation.v` |
| $\mathrm{balanced}$ | Transaction amounts sum to zero | `coq/DoubleEntry.v` |
| $\mathrm{debt\_outstanding}$ | Opened minus settled proof debt | `coq/HolographicLedger.v` |
| $\mathrm{CleanPaper}$ | Folio derivation with no fabrication debt | `hkdsl/ParrFolioAlgebra.lean` |
| $S = 2^{1074}$ | Cloq exact scale for binary64 | `cloq/coq/Cloq.v` |
| $2^{-40}$ | Cloq backward-error threshold | `cloq/coq/Cloq.v` |
| $\lVert \cdot \rVert_\infty$ | Infinity norm (maximum absolute value) | `cloq/coq/Cloq.v` |

## Mathematical Architecture

The foundation is exact rational arithmetic. There are no floats anywhere in the financial mathematics. Money is `Rational` (Haskell) and `Q` (Coq), and every operation is exact.

![Rational operations](rational-operations.svg)

### Transfer and conservation

A transfer moves `x` from account `a` to account `b`:

```
transfer a b x = (a - x, b + x)
```

Conservation is the theorem that the total does not change:

```
(a - x) + (b + x) = a + b
```

This is proved for integers and for rationals: `transfer_conservation` and `qtransfer_conservation` in [coq/LedgerConservation.v](coq/LedgerConservation.v), and `transfer_conservation` in [lean/Transfer.lean](lean/Transfer.lean). The no-overdraft companion (`transfer_no_overdraft`, `qtransfer_no_overdraft`) proves that a transfer cannot take more than the source holds.

### Double-entry accounting

A transaction is balanced when its amounts sum to zero:

```
balanced tx  ⟺  qsum tx == 0
```

A ledger of balanced transactions sums to zero. This is `balanced_transfer` and `ledger_conservation` in [coq/DoubleEntry.v](coq/DoubleEntry.v), and `balanced` / `ledgerTotal` in [haskell/Ledger.hs](haskell/Ledger.hs).

![Double-entry](double-entry.svg)

The aggregate invariant is zero net creation: value is moved, never created or destroyed by a transfer. The accounting identity alone does not establish that every proof settlement is correct — it establishes that the books balance. Whether a particular settlement is justified is a separate question, answered by the proof evidence for that obligation, not by the identity.

### Compositional settlement

Settlement is a batch of steps, each conserving the total:

```
settle_batch s xs  =  foldl settle_step s xs
```

`settle_batch_conservation` in [coq/Settlement.v](coq/Settlement.v) proves that a batch of settlement steps conserves the total, over integers and over rationals. The Haskell mirror is `settleBatch` in [haskell/Settlement.hs](haskell/Settlement.hs).

### Holographic subledgers

A proof obligation is a pair `(name, settled?)`. The holographic ledger tracks debt opened, debt settled, and debt outstanding as exact rationals:

```
debt_outstanding os  =  debt_opened os - debt_settled os
```

This is [coq/HolographicLedger.v](coq/HolographicLedger.v) and [haskell/HoloLedger.hs](haskell/HoloLedger.hs). A subledger is holographic in the sense that each entry carries its own provenance: the obligation, its status, and the evidence that settles it, so the ledger can be audited entry by entry without reconstructing the whole history.

### Exactness

Rounding is bounded, not hidden. `q_transfer_zero_error` in [coq/RoundingBounds.v](coq/RoundingBounds.v) proves that a rational transfer has zero rounding error, and `cents_floor` gives a floored-to-cents value with a proved bound (`qfloor_le_q`). There is no float rounding anywhere in the settlement path.

## Parr-Folio Algebra

Parr-Folio (PF) is a number-free proof-debt calculus. It names the ways a proof can be fabricated — the defects of a derivation — as typed propositions, and gives operations for composing them.

The vocabulary, in [hkdsl/ParrFolioAlgebra.lean](hkdsl/ParrFolioAlgebra.lean):

| Operation | Type | Meaning |
|---|---|---|
| `quillStep` | `PF → PF → PF` | A single derivation step |
| `quillWeld` | `PF → PF → PF` | Joining two derivations |
| `fibreJoin` | `PF → PF → PF` | Joining along a shared fibre |
| `sealStep` | `PF → PF → PF` | Sealing a derivation |
| `EmptyDebt` | `PF` | The empty debt |
| `Debt` | `PF → PF` | The debt of a folio |

The relations (`List PF → Prop`) are `QuillStep`, `QuillWeld`, `FibreJoin`, `SealStep`, and `CleanPaper`. A folio derivation is `CleanPaper` when it carries no fabrication debt. The defect predicates — `Fabricated`, `CircularReference`, `BrokenAuditTrail`, `AttestedWithoutProof`, `ClaimedClosedWithoutKernel`, and the rest — are typed provenance defects: each names a specific way a claim can fail to be grounded.


## Financial Computation

The financial mathematics is implemented over exact rationals (`Q` in Coq, `Int`/`Rational` in Lean and Haskell). Finite implementations are distinguished from continuous objectives: where the mathematics is continuous (Black-Scholes, Itô calculus, martingales), the implementation is a finite, discrete model, and the README says so.

| Topic | Finite implementation | Source |
|---|---|---|
| Accounting conservation | Transfer conserves the total, over `Z` and `Q` | [coq/LedgerConservation.v](coq/LedgerConservation.v), [lean/Transfer.lean](lean/Transfer.lean) |
| Rational settlement | Batch settlement conserves the total | [coq/Settlement.v](coq/Settlement.v) |
| Compositional contracts | Contracts over exact `Rational`, composed | [haskell/Contracts.hs](haskell/Contracts.hs) |
| Compound interest | `(1 + r)^t` over `Q`, with power lemmas | [coq/CompoundInterest.v](coq/CompoundInterest.v) |
| Discounted cash flows | `npv_discount r t = 1 / (1 + r)^t`; `npv_nil`, `npv_cons`, `npv_app`, `npv_scale` | [coq/NetPresentValue.v](coq/NetPresentValue.v) |
| Bond pricing | `bond_price r C F n`; `coupon_sum_closed` | [coq/BondPricing.v](coq/BondPricing.v) |
| Put-call parity | `payoff_identity`; `put_call_parity` | [coq/PutCallParity.v](coq/PutCallParity.v), [coq/NoArbitrage.v](coq/NoArbitrage.v) |
| Portfolio covariance | Finite sum (`fsum`) quadratic form | [coq/PortfolioVariance.v](coq/PortfolioVariance.v) |
| Kelly criterion | `kelly_fraction b p q = (b*p - q) / b`; `kelly_fraction_nonpos` | [coq/KellyCriterion.v](coq/KellyCriterion.v) |
| Finite stochastic mathematics | Finite sums, partitions, discrete Itô formula | [lean/ItoCalculus.lean](lean/ItoCalculus.lean), [lean/ConvexPortfolio.lean](lean/ConvexPortfolio.lean) |
| Martingale theory | Finite probability, filtrations, conditional expectation, discrete martingales | [lean/Martingale.lean](lean/Martingale.lean) |
| Convex optimization | Finite-sum convex portfolio admissibility | [lean/ConvexPortfolio.lean](lean/ConvexPortfolio.lean) |
| Financial risk measures | Monetary and coherent risk measures on a finite space | [lean/RiskMeasures.lean](lean/RiskMeasures.lean) |

![Compound growth](compound-growth.svg)

![Portfolio variance](portfolio-variance.svg)

![Entropy](entropy.svg)

**Continuous objectives, finite implementations.** The Black-Scholes file ([lean/BlackScholes.lean](lean/BlackScholes.lean)) is a one-period binomial model over integers, with a no-arbitrage condition (`noArb_iff_q`), a replication identity, and a risk-neutral price — not continuous Black-Scholes. The Itô and martingale files are discrete and finite. The Kelly criterion is proved over `Q` (and over `R` in the Coq file's statement, but the verified content is the rational case). No continuous result is claimed as proved where only a finite model exists.

**No-arbitrage.** `fx_roundtrip` and `fx_no_profit` in [coq/NoArbitrage.v](coq/NoArbitrage.v) prove that an FX round-trip cannot profit from rounding, and `put_call_parity` proves the discounted European put-call parity identity over `Q`.

**Scaling identities.** [lean/SF024.lean](lean/SF024.lean) proves the exact rational identities `100000 * 32 = 1024 * 3125`, `3125 * 32 = 100000`, and `672 * 32 = 21 * 1024` (the scaling-factor correction: the true factor is 99840 with remainder 672, not 100000).

## Proof-Debt Architecture

Every unproved statement is an obligation in the ledger, and the ledger conserves it. The lifecycle is: an obligation is **opened** (asserted), then **settled** (discharged by a kernel-checked proof), **refuted** (proved false under the model), or left **open**. Debt is never deleted and never silently dropped. A closure requires a kernel-checked proof with zero `sorry`/`Admitted` and clean `#print axioms` — never author attestation.

Current ledger statistics, recounted directly from [audit/proof-debt.jsonl](audit/proof-debt.jsonl) at the revision this README describes:

| Prefix | Total | Closed | Open |
|---|---|---|---|
| `SF-` 
| `PF-` 
| `QC-DEBT` 
| `README-DEBT` 
| `RH-DEBT` 
| `PY-DEBT`
| `DD-` 
| `UAD-` 
| `FAB-`



## System Architecture

```mermaid
flowchart TB
    subgraph Math["Mathematical core"]
        Coq["Coq — exact Q financial mathematics<br/>coq/ (15 files)"]
        Lean["Lean — core financial mathematics<br/>lean/ (18 files, incl. lean/mythos-isolated/)"]
        PF["Parr-Folio algebra<br/>hkdsl/ParrFolio.lean, ParrFolioAlgebra.lean"]
        Deceit["Deceit debt calculus<br/>DD-001..DD-030, 17 proved, 13 open"]
    end
    subgraph Verify["Verification"]
        Gate["verify.sh — zero-Python gate, sorry/admit gate,<br/>Coq, Lean, Haskell, Prolog, SMT"]
        Make["Makefile — verify, coq, lean, haskell, prolog, smt"]
    end
    subgraph Ledger["Proof-debt ledger"]
        JSONL["audit/proof-debt.jsonl — 6,123 entries"]
        Registry["audit/theorem-registry.jsonl — 160 entries"]
    end
    subgraph Compute["Computation"]
        Haskell["Haskell — exact Rational runtime<br/>haskell/ (10 files)"]
        K["K (Klong) — exact rational money<br/>k/ (5 files)"]
        C["C — sf026 ops<br/>c/sf026_ops.c"]
        Mythos["Mythos compiler<br/>mythos-compiler/ (4 files, Lean — Python removed)"]
        MythosC["Mythos core (C11)<br/>mythos-c/ (7 files) — binary semantics, workman's calculator"]
    end
    subgraph Ports["Ports"]
        Quantabeta["quantabeta-core-port/ — 93 files, 5 languages"]
        Devflow["devflow-finance-twin-csharp/ — 53 files"]
        Assertica["assertica/ — 8 files"]
    end
    subgraph Front["Front end"]
        Dylan["Dylan Apple Workshop<br/>dylan-apple-workshop/ (17 files)"]
        Voxel["Voxel heartbeat renderer<br/>voxel/ (4 files)"]
        Pages["GitHub Pages — ahmadaliparr.github.io/sovereign-finance"]
    end
    Math --> Verify
    Math --> Ledger
    Compute --> Verify
    Ledger --> Verify
    Dylan --> Pages
    Voxel --> Pages
    Ports --> Math
```

## Implementation Matrix

| Subsystem | Language | Mathematical responsibility | Verification status | Source |
|---|---|---|---|---|
| Exact rational finance | Coq (`Q`) | Conservation, double-entry, settlement, NPV, bonds, put-call parity, variance, Kelly | Kernel-checked (`coqc`) via `verify.sh` | [coq/](coq/) |
| Core financial Lean | Lean 4 (core, no Mathlib) | Transfer, HKDSL, scaling, primes, Black-Scholes (binomial), convex portfolios, Itô (discrete), martingales (finite), risk measures | Kernel-checked (`lean`) via `verify.sh` | [lean/](lean/) |
| Parr-Folio algebra | Lean 4 (core) | Proof-debt calculus: 470 + 500 abstract propositions, models, 3 refutations | Propositions open; models proved; 3 refuted | [hkdsl/ParrFolio.lean](hkdsl/ParrFolio.lean), [hkdsl/ParrFolioAlgebra.lean](hkdsl/ParrFolioAlgebra.lean) |
| Deceit debt | Lean 4 (core), Coq (`Q`), Haskell, Prolog, SMT-LIB | Deceit-debt calculus: `DeceitDebt(c) := ClaimedVerified(c) ∧ ¬EvidenceVerified(c)`; 10 liability classes; double-entry conservation; DD-001..DD-030 | 17 theorems kernel-checked (Lean 17, Coq 9); Haskell 16/16; Prolog PASS; SMT 6/6 `unsat`; 13 open | [lean/DeceitDebt.lean](lean/DeceitDebt.lean), [coq/DeceitDebt.v](coq/DeceitDebt.v), [haskell/DeceitDebt.hs](haskell/DeceitDebt.hs), [prolog/deceit_debt.pl](prolog/deceit_debt.pl), [smt/DeceitDebt.smt2](smt/DeceitDebt.smt2) |
| Quantum-circuit debt | Lean 4 (core) | 5,000 circuit obligations (definitions) | Per-obligation verdicts recorded in [qc-debt-compiler/generated/qc-obligations.jsonl](qc-debt-compiler/generated/qc-obligations.jsonl) | [hkdsl/QuantumCircuitDebt.lean](hkdsl/QuantumCircuitDebt.lean) |
| Exact runtime | Haskell | `Rational` money, double-entry, settlement, compositional contracts | Executable checks (`runghc Check.hs`) via `verify.sh` | [haskell/](haskell/) |
| Klong runtime | K (Klong) | Exact rational money, ledger, holographic ledger | ngn/k checks (SF-020 closed) | [k/](k/) |
| SMT solvency | SMT-LIB 2 | Solvency and exposure (expect `unsat`) | `z3` via `verify.sh` | [smt/](smt/) |
| Prolog checks | Prolog | Executable checks | `swipl` via `verify.sh` | [prolog/](prolog/) |
| Mythos compiler | Lean 4 (core) (4 files, 0 Python) | Recursive mathematical compiler (Lean 4) | Python implementation removed (0 Python files remain); the 18/18 Python test result is historical — the files it tested are gone | [mythos-compiler/](mythos-compiler/) |
| Mythos core (C11) | C11 | Binary semantics stripped from Mythos: exact-rational evaluator, binary encoding (tag bytes 0x01–0x07), workman's calculator, EBNF grammar; `--lean` emits core-Lean defs | `WORKMAN: PASS` (22 checks); Lean defs compile | [mythos-c/](mythos-c/) |
| C operations | C11 | SF-026 operations | `gcc`, `TOTAL=48` via `make sf026-ops` | [c/sf026_ops.c](c/sf026_ops.c) |
| Ports | Haskell, Scala, Coq, OCaml, V, C# | Ported mathematics (quantabeta, devflow, assertica) | Per-port verification; see [docs/REFERENCE.md](docs/REFERENCE.md) | [quantabeta-core-port/](quantabeta-core-port/), [devflow-finance-twin-csharp/](devflow-finance-twin-csharp/), [assertica/](assertica/) |
| Front end | Swift, C, JS, CSS | Dylan protocol workshop, voxel heartbeat renderer | Swift requires `swiftc`; C requires `gcc` | [dylan-apple-workshop/](dylan-apple-workshop/), [voxel/](voxel/) |
| Proof-debt ledger | JSONL / Markdown | Obligation lifecycle, 6,123 entries | Recounted from [audit/proof-debt.jsonl](audit/proof-debt.jsonl) | [audit/](audit/) |
| Hermetic Crystallization | C++17, Coq, F*, EasyCrypt, Q#, `.hao` | HERMETIC computational architecture: native core, array engine, P-machine, quantum lambda calculus, NAND hardware | Coq 6/6 kernel-checked, 39/39 theorems closed, 0 axioms; C++17 harness 303/303; manifests 53/53 + 111/111 + 126/126 | [hermetic-crystallization/](hermetic-crystallization/) |
| Cloq (CLOQ v0.1) | q, Coq, K (ngn/k reference), shell | Pivoted Gaussian elimination in q; independent Coq checker certifying a candidate against an exact backward-error bound ($2^{-40}$); `check_sound` kernel-checked | `coqc` 8.18.0 exit 0, `coqchk` zero axioms; 8/8 fixture verdicts; SHA256SUMS 25/25; native q execution requires KX q | [cloq/](cloq/) |

## Hermetic Crystallization 

Hermetic Crystallization is the HERMETIC computational architecture (Phase 11 mandate), delivered as draft pull request [#8](https://github.com/AHMADALIPARR/sovereign-finance/pull/8) and merged 2026-12-02T12:30:01Z. It is the implementation, not a proposal. The tree lives under [hermetic-crystallization/](hermetic-crystallization/).

![Hermetic Crystallization architecture](hermetic-crystallization-architecture.svg)

### Delivery

| Item | Detail |
|---|---|
| Pull request | [#8](https://github.com/AHMADALIPARR/sovereign-finance/pull/8) — "[DRAFT] HERMETIC-RELEASE-001: hermetic-crystallization" |
| Merged | 2026-12-02T12:30:01Z, merge commit `b3be3a92cc7a3c73625b30be33765c58ff27e4af` |
| Branch | `hermetic-crystallization` @ `ad68106a79dd80cd138dafec518fbabb513cb020` (parent: main `7da94a4f`) |
| Change | 127 files added, 13,306 additions, 0 deletions |
| Repository | 606 → 733 tracked files |
| Verified source | 113 files: C++17, Coq, F*, EasyCrypt, Q#, `.hao` fixtures, ledger, receipts |
| Independent receipts | 13 files in [hermetic-crystallization/delivery/drill-002/](hermetic-crystallization/delivery/drill-002/) |
| Manifest | [hermetic-crystallization/BRANCH-SHA256SUMS](hermetic-crystallization/BRANCH-SHA256SUMS) — 126/126 OK |

### Architecture

```mermaid
flowchart TB
    subgraph Core["Native core — C++17 (src/)"]
        Bits["bits — NAND algebra"]
        Rat["rational — exact rationals"]
        Arr["array — Hermetic Array"]
        PM["pmachine — P-machine"]
        Gram["grammar — lexer/parser/AST"]
        Sym["symbolic — Wolfram-role frontend"]
        QL["qlambda — quantum lambda calculus"]
        HW["hw — NAND circuits, RAM"]
    end
    subgraph Proofs["Foundations"]
        Coq["Coq — 6/6 kernel-checked<br/>39/39 theorems closed, 0 axioms"]
        FStar["F* — refinements (sketches)"]
        EC["EasyCrypt — crypto specs (sketches)"]
        QS["Q# — quantum backend (sketches)"]
    end
    subgraph Evidence["Evidence"]
        Hao[".hao fixtures — 173 checks, 5/5 pass"]
        Led["ledger/ — unified debt, FCD ledger"]
        Rec["receipts/ — SHA256SUMS 53/53<br/>SHA256SUMS-FULL 111/111"]
    end
    subgraph Admission["Admission"]
        FRG["Fabrication Remediation Gate (FRG v2.0)"]
        Drill["Independent DRILL auditor — 3 attempts"]
    end
    Core --> Proofs
    Core --> Evidence
    Evidence --> Admission
    Proofs --> Admission
```

### Verification

| Check | Result | Evidence |
|---|---|---|
| Coq kernel | 6/6 files exit 0, 39/39 theorems closed, zero axioms | [hermetic-crystallization/delivery/drill-002/DRILL-REPORT-002-ATTEMPT-3.md](hermetic-crystallization/delivery/drill-002/DRILL-REPORT-002-ATTEMPT-3.md) |
| Lean (core) | 8/8 files exit 0 | DRILL-002 attempt 2, C-22 |
| C++17 harness | 303/303 checks, 61/61 negative tests, 9/9 mutations detected, 0 survived | HERMETIC-RAW-001 receipt |
| ENKI advisory | Genuine local inference, server log cross-checked to 2 decimals | DRILL-002 attempt 3, C-20 |
| Manifests | SHA256SUMS 53/53 OK, SHA256SUMS-FULL 111/111 OK, BRANCH-SHA256SUMS 126/126 OK | [hermetic-crystallization/receipts/](hermetic-crystallization/receipts/) |
| Blob integrity | 6/6 spot-checked blob hashes match remote (local `git hash-object` == remote blob SHA) | Delivery verification, 2026-12-02 |

### DRILL-002 debt accounting

DRILL-002 closed UNRESOLVED (terminal). 11 of 17 discharged, 6 locked residual. Historical debt is preserved, not erased.

![DRILL-002 debt accounting](drill-002-debt.svg)


### Production admission

| Item | Status |
|---|---|
| Simulated components admitted | No |
| Historical contradictions erased | No |
| Codespace acceptance established | No |
| Full release accepted | No |


## Cloq (CLOQ v0.1)

CLOQ v0.1 is a q / Coq numerical solver: a pivoted Gaussian elimination solver in q, with an independent Coq checker that certifies a candidate solution against an exact backward-error bound. The tree lives under [cloq/](cloq/). Native execution requires KX q.

![Cloq pipeline](cloq-pipeline.svg)

### Pipeline

```mermaid
flowchart LR
    Req["request.ksb<br/>CLA1, n, A, b"] --> Q["q solver<br/>partial-pivot Gaussian<br/>elimination"]
    Q --> Cand["candidate.ksb<br/>CLX1, n, x"]
    Cand --> B2C["bytes-to-Coq<br/>data-only byte emission"]
    B2C --> Coq["Cloq.v / Receipt.v<br/>checker + proof"]
    Coq --> Kernel["coqc + coqchk<br/>kernel check"]
    Kernel --> Adm["admitted result"]
```

| Stage | Input | Output | Implementation |
|---|---|---|---|
| Request | `request.ksb` | Parsed matrix `A`, RHS `b`, dimension `n` | `cloq/q/ksb.q`, `cloq/q/main.q` |
| Solve | `A`, `b` | Candidate solution `x` | `cloq/q/solver.q` |
| Candidate | `x` | `candidate.ksb` | `cloq/q/main.q` |
| Translate | `request.ksb`, `candidate.ksb` | Coq byte lists | `cloq/tools/bytes-to-coq.sh` |
| Check | Byte lists | `check req res = true` or `false` | `cloq/coq/Cloq.v` |
| Certify | `Cloq.v`, `Receipt.v` | Kernel-checked admission | `cloq/tools/certify.sh`, `coqc`, `coqchk` |

### Central theorem — check_sound

```math
\mathrm{check}(req, res) = \mathrm{true} \implies \mathrm{certified}(req, res)
```

In Coq (`cloq/coq/Cloq.v`):

```coq
Theorem check_sound req res : check req res = true -> certified req res.
```

`certified req res` is `exists n a b x, request req = Some (n,a,b) /\ response res n = Some x /\ backward (rows n a) b x`. The proof destructs the request and the response and applies `backcheck_sound` (`backcheck a b x = true -> backward a b x`). `Qed`, no `Admitted`, no `sorry`.

Acceptance is the exact scaled residual bound:

```math
\lVert r \rVert_\infty \cdot 2^{40} \le D, \qquad D = \lVert M \rVert_\infty \lVert y \rVert_\infty + \lVert v \rVert_\infty \cdot S
```

$S = 2^{1074}$, $M = S \cdot A$, $v = S \cdot b$, $y = S \cdot x$, $r = v \cdot S - M \cdot y$. Threshold $2^{-40} \approx 9.095 \times 10^{-13}$. Coq evaluates the inequality with arbitrary-precision integers. It checks both CRCs, both message formats, dimensions, finite encodings, and the exact residual independently.

### Verification

| Check | Result | Evidence |
|---|---|---|
| Coq kernel (`coqc` 8.18.0) | `Cloq.v` exit 0 | 2026-12-02 |
| Coq kernel re-check (`coqchk`) | Modules successfully checked, Axioms: none | 2026-12-02 |
| `check_sound` | Proved, `Qed`, zero axioms | `cloq/coq/Cloq.v` |
| Fixture verdicts | 8/8 matched | `cloq/AUTHORING-CHECKS.txt` |
| SHA256SUMS | 25/25 OK, 0 failed | `cloq/SHA256SUMS` |
| Shell syntax | Passed | `cloq/AUTHORING-CHECKS.txt` |
| `cloq/source/binary.k` byte comparison | Passed (unmodified reference) | `cloq/AUTHORING-CHECKS.txt` |


### Wire protocol

| Field | Value |
|---|---|
| Endianness | Big-endian, all integers and FP64 words |
| Envelope | Magic `KSB+` (4), version 1 (u16), header length 20 (u16), flags 0 (u16), reserved 0 (u16), payload size (u32), CRC-32/ISO-HDLC of payload (u32), payload |
| Trailing bytes | None permitted |
| Maximum payload | 16,777,216 bytes |
| Solver dimension | 1..32 |
| Request payload | ASCII `CLA1`, `n:u32`, `n*n` binary64 matrix entries (row-major), `n` binary64 RHS entries |
| Response payload | ASCII `CLX1`, `n:u32`, `n` binary64 solution entries |
| CRC | CRC-32/ISO-HDLC; CRC is not authentication |
| Nonfinite numbers | Rejected by the solver protocol (KSB+ itself can encode them) |
| Signed zero | Preserved on the wire; Coq maps either sign to exact integer zero |

### Implementation inventory

| File | Responsibility |
|---|---|
| `cloq/q/ksb.q` | Canonical binary primitives, CRC, envelope and problem codec |
| `cloq/q/solver.q` | Partial-pivot Gaussian elimination with back substitution; nonfinite intermediate checks |
| `cloq/q/main.q` | Native binary preflight, request/response file driver |
| `cloq/coq/Cloq.v` | Independent byte parser, CRC, exact binary64 decoding, residual checker, reflection theorem, edge examples |
| `cloq/tools/bytes-to-coq.sh` | Data-only unsigned byte emission into a Coq list; no arbitrary source interpolation |
| `cloq/tools/certify.sh` | Creates `Receipt.v`; requires kernel compilation and `coqchk`; optional persistent receipt |
| `cloq/tools/run.sh` | Snapshots input, invokes q and verifier; copies result only after acceptance |
| `cloq/tests/check.sh` | 8 expected Coq verdicts, 3 native q success paths, singular rejection |
| `cloq/fixtures/` | 12 independent precomputed wire-format fixtures (not q benchmark evidence) |
| `cloq/source/binary.k` | Original KSB+ layer 0 reference for ngn/k, unmodified |
| `cloq/Makefile` | `make check`, `make demo` |
| `cloq/README.md` | Cloq documentation |
| `cloq/PROOF-DEBT.md` | Cloq verification ledger |
| `cloq/SHA256SUMS` | SHA-256 manifest, 25/25 OK |
| `cloq/AUTHORING-CHECKS.txt` | Reference-check results |


## Verification

Supported build commands (all checked against the files in this revision):

```bash
./verify.sh        # full gate: zero-Python, sorry/admit, Coq, Lean, Haskell, Prolog, SMT
make verify        # Coq + Lean + Haskell + Prolog + SMT
make coq           # Coq only (6 files in Makefile; verify.sh covers 13)
make lean          # Lean only (Transfer, HKDSL, SF024, SF025, SF026)
make haskell       # runghc Check.hs
make prolog        # swipl checks.pl
make smt           # z3 Solvency.smt2, Exposure.smt2 (expect unsat)
make sf026-ops     # gcc c/sf026_ops.c; expects TOTAL=48
```

**Verification boundaries, distinguished honestly.**

| Kind | What it is | Status |
|---|---|---|
| Kernel proofs | Coq (`coqc`) and Lean (`lean`) theorems with zero `sorry`/`Admitted` | The 13 Coq files and the 6 Lean files in `verify.sh` are kernel-checked |
| Runtime tests | Haskell executable checks, Prolog checks, SMT `unsat` | Run by `verify.sh` |
| Semantic models | ParrFolio model theorems (470 + 497), 3 refutations | Proved about the model, not discharges of the abstract propositions |
| Verification records | `audit/receipts/` (21 JSON files) | JSON verification records |
| Author attestations | Statements in prose | Not proof; never counted as closure |
| Open propositions | The 6,100 open ledger entries, including the 470 + 500 ParrFolio propositions and the 13 deceit-debt obligations | Open until kernel-checked |

**Current gate state.** The `verify.sh` zero-Python gate was last recorded **failing** on 17 Python files in `mythos-compiler/`; those files have since been removed (0 Python files remain in `mythos-compiler/`, 0 in the repository). The sorry/admit gate scans `coq lean haskell k` and passes on those directories.

## Church numerals on rope memory

![Church numerals on rope memory](flt-rope/church-numerals-rope.mp4)

Church numerals on the ferrite rope memory: 0 ≜ λf.λx.x, 1 ≜ λf.λx.f x, 2 ≜ λf.λx.f(f x), 3 ≜ λf.λx.f(f(f x)). Rope implementation: [flt-rope/FLTRope.hpp](flt-rope/FLTRope.hpp), [flt-rope/FLTRope.cpp](flt-rope/FLTRope.cpp), [flt-rope/AGC.agc](flt-rope/AGC.agc), [flt-rope/raw-church/](flt-rope/raw-church/). Church formalization: [church-chapel/](church-chapel/). Lean rope file: [lean/FLTRope.lean](lean/FLTRope.lean).

## Repository Navigation

| Directory | Contents |
|---|---|
| [coq/](coq/) | 15 Coq files — exact rational financial mathematics, incl. deceit-debt accounting |
| [lean/](lean/) | 18 Lean files, incl. `lean/mythos-isolated/` — core financial mathematics, incl. deceit debt |
| [hkdsl/](hkdsl/) | 24 files — ParrFolio algebra, models, quantum-circuit debt, RH debt |
| [hee/](hee/) | 9 files — HEE Fermat obligations over F_Q (Pocklington prime, six obligations) |
| [haskell/](haskell/) | 10 files — exact `Rational` runtime and contracts, incl. deceit-debt model |
| [k/](k/) | 5 files — Klong exact rational money and ledger |
| [audit/](audit/) | 36 files — proof-debt ledger, registry, receipts, audits, deceit-debt fixtures |
| [qc-debt-compiler/](qc-debt-compiler/) | 31 files — quantum-circuit debt compiler, obligations, Lean layers, C references |
| [mythos-compiler/](mythos-compiler/) | 4 files — recursive compiler (Lean 4; Python removed, 0 Python files remain) |
| [mythos-lean/](mythos-lean/) | 1 file — Mythos Lean syntax |
| [mythos-c/](mythos-c/) | 7 files — Mythos core in C11 (binary semantics, workman's calculator) |
| [c/](c/) | 1 file — SF-026 C operations |
| [prolog/](prolog/) | 4 files — Prolog checks, incl. deceit-debt classification |
| [smt/](smt/) | 34 files — SMT solvency, exposure, and deceit-debt conservation |
| [quantabeta-core-port/](quantabeta-core-port/) | 93 files — partition + entropy ports, 5 languages |
| [devflow-finance-twin-csharp/](devflow-finance-twin-csharp/) | 53 files — C# finance twin |
| [assertica/](assertica/) | 8 files — assertica port |
| [dylan-apple-workshop/](dylan-apple-workshop/) | 17 files — Dylan protocol workshop (Swift) |
| [voxel/](voxel/) | 4 files — heartbeat voxel renderer (C + images) |
| [treasury/](treasury/) | 3 files — treasury kernel |
| [imports/](imports/) | 2 files — imports |
| [pq/](pq/) | 2 files |
| [lean-toolchain](lean-toolchain) | Lean toolchain file |
| [.github/workflows/](.github/workflows/) | 2 files — CI workflows (devflow, quantabeta) |
| [hermetic-crystallization/](hermetic-crystallization/) | 313 files — HERMETIC computational architecture (PR #8, merged 2026-12-02) |
| [hermetic-array/](hermetic-array/) | 167 files — HERMETIC-Ω geometric array language (C11 engine, BQN interpreter) |
| [vanishing-calculator/](vanishing-calculator/) | 122 files — vanishing calculator |
| [cloq/](cloq/) | 26 files — CLOQ v0.1 q / Coq numerical solver (`check_sound` kernel-checked) |
| [sovereign-bom/](sovereign-bom/) | 43 files — software / crypto / provenance / hardware bills of materials |
| [flt-rope/](flt-rope/) | 13 files — Ferrite rope memory — FLTRope C++ implementation, AGC model, raw Church / AGC rope micro-model, Church numerals demo video |
| [church-chapel/](church-chapel/) | 19 files — Church encoding, typed lambda calculus, beta reduction, type preservation, normalization, Fermat arithmetic |
| [docs/REFERENCE.md](docs/REFERENCE.md) | Complete file-by-file reference (316 files at time of writing; predates the PR #8 merge and the Cloq fold-in) |


## Addendum: bridge, COBOL library, law engine, ledger

This addendum documents four top-level directories the sections above do not
name: `bridge/`, `cobol/`, `dqt/`, and `law-engine/`. Counts are from the
repository tree at main `eef69217`.

![Architecture](docs/readme/architecture.svg)

### QLAM bridge (`bridge/qlam/`)

3 files, 12,072 bytes: `Main.hs` (9,122), `CONTRACT.md` (1,750),
`run-tests.sh` (1,200). Protocol `QLAM-BRIDGE 1`: explicit version
negotiation, mismatch or missing header exits 2. Wire directives are `tx`
blocks of `UNIT ACCOUNT NUM DEN`, `carto STATE EVENT`,
`triton NUM DEN NUM DEN` (scalar, vector), `cobol ACCOUNT NUM DEN NUM DEN`
(debit, credit), and `obligation settled|outstanding NAME...`. Arithmetic is
exact `Rational` (`NUM % DEN`, `DEN != 0`): no float, no SQL `REAL`, no
silent rounding. Single-unit transactions must balance to zero, TRITON
scalar must equal vector, COBOL debit must equal credit, else exit 1.
Sovereign Finance is the arithmetic authority; QLAM is the execution side
(CARTO/TRITON/COBOL/Archivum). Neither side certifies the other's execution.

### COBOL library (`cobol/`)

13 files, 115,519 bytes: 12 canonical source files plus `INTEGRATION.txt`.
Programs: `ACHMATRIX.CBL`, `ACHRTRN.CBL`, `ARCHIVE-SEGMENT.CBL`,
`BATCH-INGEST.CBL`, `COBILT-ACH-TREASURY.CBL`,
`COBILT-DATAWORM-TREASURY.CBL`, `RECONCILE-LEDGER.CBL`,
`SOV_RECORD_GATE.CBL`, `vault_treasury.cbl`. Copybooks: `CONSOLIDATION.cpy`,
`WORM-RECORD.CPY`. IBM i RPG interface: `SEB_EVENT_COPYBOOK.rpgle`.
Source is verbatim and unmodified. Compile state (`cobol/INTEGRATION.txt`, GnuCOBOL 3.1.2):
`vault_treasury.cbl` compiles free-format exit 0, ELF 80,944 bytes.
The other eight programs exit nonzero under `cobc` as supplied (fixed/free
format and copybook errors itemized in `INTEGRATION.txt`); their ACH, batch,
reconcile, and archive programs do not compile as supplied.
RPG, Ada/SPARK, PL/I, and INTERCAL interfaces require compilers or
upstream sources named in `INTEGRATION.txt`.

### Law engine (`law-engine/`)

363 files, 2,472,349 bytes, imported verbatim from
`qlam-proof-debt-gate` main `effbe74a` (PR #40, head `e601f4ee`, merged
into main `eef69217`). No source was rewritten in the import.

| Directory | Files | Contents |
|---|---|---|
| `law-engine/cobalt-transformer-twin/` | 238 | COBOL transformer twin, TRITON vector path |
| `law-engine/native/` | 43 | REXX orchestration, COBOL ledger, Haskell, Rust FSM adapter, Node governance |
| `law-engine/carto/` | 40 | CARTO sovereign law engine: Prolog, corpus, kernels, modules |
| `law-engine/perl-excision/` | 11 | Perl excision gate and semantic inventory |
| `law-engine/evidence-archive/` | 6 | Archived evidence records |
| `law-engine/second-workspace/` | 6 | COBOL copybook second workspace |
| `law-engine/triton-chain/` | 6 | CARTO -> REXX -> TRITON -> COBOL -> Archivum chain |
| `law-engine/bridge/` | 3 | QLAM bridge consumption side |
| `law-engine/copybook-workspace/` | 2 | COBOL copybook workspace |
| `law-engine/source-register/` | 2 | Source and ELF register |
| `law-engine/archivum/` | 1 | Archivum WORM seal |

CARTO upstream is pinned at `c5d9c1df1259f379c00cdf391777da864274d7d4`
(`law-engine/carto/PROVENANCE.md`) and carries the Sovereign Source License
v1.0 (`law-engine/carto/LICENSE`), distinct from this repository's
AGPL-3.0-only license below. Execution chain: CARTO state/event, REXX
orchestration, TRITON scalar/vector equality, exact Rational validation in
this repository, COBOL copybook commit, Archivum seal.

### `dqt/`

1 file, 150,862 bytes: `dqt/ADR024_CanonicalQuotient.v`.

### Ledger addendum

QLAM obligation ledger as recorded in `bridge/qlam/CONTRACT.md` and
exercised by `bridge/qlam/run-tests.sh`:

| Account | Settled |
|---|---|
| VO credit | 889 |
| Lean credit | 41 |
| Lean repaired | 16 |
| Settled total | 946 |
| Residual outstanding | 133 |
| Obligations total | 1,079 |

889 + 41 + 16 = 946; 946 + 133 = 1,079. Amounts cross the bridge as exact
rationals (`NUM % DEN`); float accounting is zero in this path. The
residual 133 remains outstanding; no settlement of it is recorded in these
sources.

![Ledger](docs/readme/ledger.svg)

### Measured checks

Measured 2026-12-23; raw command, exit, and wall time.
Credited/canonical benchmark suites were not rerun.

| Check | Command | Exit | Result | Wall |
|---|---|---|---|---|
| Bridge tests (9 cases) | `sh bridge/qlam/run-tests.sh` (GHC 9.4.7, includes build) | 0 | 9/9 expected exits (ok 0; version mismatch/missing/malformed 2; unbalanced, TRITON mismatch, COBOL mismatch, cross-unit, zero-denominator 1) | 1.016 s |
| Vault treasury | `cobc -x -free cobol/vault_treasury.cbl` (GnuCOBOL 3.1.2) | 0 | ELF 80,928 bytes; run exit 0 status `SEALED` recorded in `cobol/INTEGRATION.txt` | 0.212 s compile |
| COBOL library compile | `cobc` fixed and free, 9 programs | 1 / 13 | 1 of 9 compiles as supplied; 8 exit nonzero verbatim (`cobol/INTEGRATION.txt`) | recorded |

![Benchmarks](docs/readme/benchmarks.svg)

Diagrams in this addendum are new files under `docs/readme/`, generated by
`docs/readme/gen-svg.hs` (node, label, and bar bounds fail the render).

## Authorship and License

Copyright (C) 2026 AHMADALIPARR. All original work in this repository is by Ahmad Ali Parr.

License: **dual — GNU Affero General Public License v3.0 only** ([LICENSE](LICENSE), `AGPL-3.0-only`) **OR a commercial license**. The open-source terms are the AGPLv3; a commercial license is available from the author for uses the AGPLv3 does not cover. Commercial license terms are the author's to provide; they are not stated in this repository.

| License | Terms | Availability |
|---|---|---|
| AGPL-3.0-only | [LICENSE](LICENSE) | In this repository |
| Commercial | Terms on request from the author | Contact the author |

The `assertica/` subdirectory carries its own license ([assertica/LICENSE](assertica/LICENSE)). The `hermetic-array/` subdirectory is dual-licensed AGPL-3.0 with Sovereign Leviathan additional terms (see `hermetic-array/LICENSE-SOVEREIGN-LEVIATHAN`).

No file in this repository is used under a license other than the one stated for it. If a ported file's upstream license differs, the port is labeled with its source and the repository license governs the port as written here.

## Artifact Ledger

| Ref / ID | Domain | Artifact Path | Compiler / Gate | Verification | Status |
|---|---|---|---|---|---|
| `SF-MATH-01` | Custom Math | `coq/` | Coq | Path exists on main | `ACTIVE` |
| `SF-MATH-02` | Custom Math | `lean/` | Lean 4 | Path exists on main | `ACTIVE` |
| `SF-MATH-03` | Custom Math | `math/fermat/FermatFactorization.v` | Coq | Path absent on main | `MISSING` |
| `SF-HKDSL-01` | DSL | `hkdsl/` | Lean 4 / Coq | Path exists on main | `ACTIVE` |
| `SF-GATE-01` | L0 Gate | `l0_gate.pl` | Perl | Path exists on main | `ACTIVE` |
| `SF-GATE-02` | Release | `gates/gen_sbom.pl` | Perl | Path exists on main | `ACTIVE` |
| `SF-GATE-03` | Release | `gates/gen_ledger_readme.pl` | Perl | Path exists on main | `ACTIVE` |
| `SF-COBOL-01` | Ledger / ACH / Treasury | `cobol/` | COBOL | Path exists on main | `ACTIVE` |
| `SF-TREASURY-01` | Treasury | `treasury/zk/` | - | Path exists on main | `ACTIVE` |
| `SF-BRIDGE-01` | Bridge | `bridge/qlam/` | Haskell | Path exists on main | `ACTIVE` |
| `SF-LAW-01` | Law Engine | `law-engine/` | COBOL / REXX / Perl | Path exists on main | `ACTIVE` |
| `SF-SBOM-01` | Release | `sovereign-bom/SBOM.spdx.json` | SPDX | Path exists on main | `ACTIVE` |
| `SF-SBOM-02` | Release | `sovereign-bom/SBOM.cyclonedx.xml` | CycloneDX | Path exists on main | `ACTIVE` |
| `SF-SBOM-03` | Release | `sovereign-bom/CBOM.cyclonedx.json` | CycloneDX | Path exists on main | `ACTIVE` |
| `SF-SBOM-04` | Release | `sbom.cdx.json` | CycloneDX | Path absent on main | `MISSING` |
| `SF-DOCS-01` | Documentation | `docs/REFERENCE.md` | - | Path exists on main | `ACTIVE` |
| `SF-DOCS-02` | Documentation | `docs/README-ledger-prior.md` | - | Path exists on main | `ACTIVE` |

### Ledger formats

![Artifact Ledger](docs/readme/artifact-ledger.svg)

![Ledger baseline](docs/readme/ledger-baseline.svg)

Generated by `gates/gen_ledger_svg.pl` from the Artifact Ledger row counts
(ACTIVE 15, MISSING 2) and the ledger addendum counts
(889 + 41 + 16 counted/credited, 133 residual, 1,079 total).

ASCII:

```text
Artifact Ledger        ACTIVE  ############### 15
                       MISSING ##               2
Ledger baseline        vo_credit      889
                       lean_credit     41
                       lean_repaired   16
                       residual       133
                       total         1079
```

MathJax:

$$
\mathrm{counted} = 889 + 41 + 16 = 946
$$

$$
\mathrm{total} = \mathrm{counted} + \mathrm{residual} = 946 + 133 = 1079
$$

$$
\mathrm{artifact\ rows} = \mathrm{ACTIVE} + \mathrm{MISSING} = 15 + 2 = 17
$$

### Architecture diagrams (ASCII)

System Architecture:

```text
Mathematical core: Coq coq/ | Lean lean/ | Parr-Folio hkdsl/ | Deceit debt DD-001..DD-030
        |                         |
        v                         v
Verification: verify.sh, Makefile   Proof-debt ledger: audit/proof-debt.jsonl,
        ^                           audit/theorem-registry.jsonl
        |
Computation: Haskell haskell/ | K k/ | C c/sf026_ops.c |
             Mythos mythos-compiler/ | Mythos C mythos-c/
Ports: quantabeta-core-port/ | devflow-finance-twin-csharp/ | assertica/ --> Mathematical core
Front end: dylan-apple-workshop/ + voxel/ --> GitHub Pages
```

Hermetic Crystallization:

```text
Native core: bits -> rational -> array -> pmachine -> grammar -> symbolic -> qlambda -> hw
        |
        v
Foundations: Coq | F* | EasyCrypt | Q#
        |
        v
Evidence: .hao fixtures | ledger/ | receipts/
        |
        v
Admission: Fabrication Remediation Gate (FRG v2.0) | Independent DRILL auditor
```

Cloq pipeline:

```text
request.ksb --> q solver --> candidate.ksb --> bytes-to-Coq
            --> Cloq.v / Receipt.v --> coqc + coqchk --> admitted result
```
