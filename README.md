# Sovereign Finance

**Managerial accounting as constructive mathematics, with every obligation accounted for as proof debt.**

[![License: AGPL v3](https://img.shields.io/badge/License-AGPL%20v3-blue.svg)](LICENSE)
[![GitHub Pages](https://img.shields.io/badge/Pages-live-brightgreen)](https://ahmadaliparr.github.io/sovereign-finance/)

Live site: [https://ahmadaliparr.github.io/sovereign-finance/](https://ahmadaliparr.github.io/sovereign-finance/) — the Dylan Apple Workshop front end, served from the `gh-pages` branch.

Sovereign Finance is a financial computation system built on exact rational arithmetic, in which managerial accounting, constructive mathematics, and financial computation are the same activity: moving value between accounts under conservation laws, and accounting for every unproved claim as a debt in a ledger. The original research contribution is the **proof-debt calculus** — a number-free algebra (Parr-Folio) that treats fabrication, the defects of a proof, as typed obligations with a lifecycle, and a **holographic subledger** that conserves proof debt the way double-entry bookkeeping conserves money.

Nothing here is a claim without a source. Every theorem, count, and status below is tied to a file in this repository. The complete file-by-file reference is [docs/REFERENCE.md](docs/REFERENCE.md).

## Sovereign Finance

Managerial accounting records value moving between accounts. Constructive mathematics records evidence moving between propositions. Financial computation prices that movement. Proof-debt accounting records what is still owed: every statement that has been asserted but not yet kernel-checked is an open obligation, and the ledger conserves it — debt is opened, settled, or refuted, never silently dropped.

The relationship is not metaphorical. The same transfer operation that moves money between two accounts is the operation that moves a proof obligation between two states, and the same conservation law governs both. A transfer that creates value from nothing is an accounting error; a proof that closes a debt without a kernel check is the same error in another ledger. This repository implements both ledgers, in the same languages, under the same verification gate.

The work is original. The Parr-Folio algebra, the holographic ledger, the exact-rational financial mathematics, and the proof-debt lifecycle are designed and implemented here, not imported from a library. Where the repository ports existing work (quantabeta, devflow, assertica), the ports are labeled as ports with their sources, and the ported mathematics is verified against its own specifications.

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

**Status, stated plainly.** The 470 statements in [hkdsl/ParrFolio.lean](hkdsl/ParrFolio.lean) and the 500 statements in [hkdsl/ParrFolioAlgebra.lean](hkdsl/ParrFolioAlgebra.lean) are `def` propositions, not proved theorems. They are open proof debt. They are not described here as completed proofs, and they are not closed in the ledger.

What is proved is the **model**. [hkdsl/ParrFolioModel.lean](hkdsl/ParrFolioModel.lean) proves 470 model theorems (one per ParrFolio statement) about a concrete semantic model, and [hkdsl/ParrFolioAlgebraModel.lean](hkdsl/ParrFolioAlgebraModel.lean) proves 497 model theorems about a model of the 500 (plus 3 refutations, below). A model theorem is a theorem about the model, not a discharge of the abstract proposition. The distinction matters: the abstract propositions remain open until a kernel-checked proof establishes `CleanPaper` for the corresponding folio derivation.

Three of the 500 are **refuted**, not proved: `PF-aaaac`, `PF-aaddc`, and `PF-abbce` have proved negations in the model. A refutation is a result, not a failure — it settles the proposition as false under the model, and it is recorded as such.

The 470 and the 500 are different statement sets (116 bodies identical). They share the algebra vocabulary and form one system, not two. The ledger carries the 470 as `PF-` entries, all open.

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
| `SF-` | 30 | 23 | 7 |
| `PF-` | 470 | 0 | 470 |
| `QC-DEBT` | 5,000 | 0 | 5,000 |
| `README-DEBT` | 500 | 0 | 500 |
| `RH-DEBT` | 50 | 0 | 50 |
| `PY-DEBT` | 17 | 0 | 17 |
| `DD-` | 13 | 0 | 13 |
| `UAD-` | 25 | 0 | 25 |
| `FAB-` | 18 | 0 | 18 |
| **Total** | **6,123** | **23** | **6,100** |

The 23 closed `SF-` entries are the settled obligations. The 6,100 open entries are the debt. The `QC-DEBT` 5,000 are quantum-circuit obligations (definitions, not proofs). The `RH-DEBT` 50 are Riemann Hypothesis obligations. The `README-DEBT` 500 are documentation obligations. The `PF-` 470 are the ParrFolio abstract propositions, all open. The `PY-DEBT` 17 are the Python files in `mythos-compiler/`, all open — each violates the zero-Python requirement. The `DD-` 13 are the deceit-debt obligations (DD-004, DD-006, DD-010, DD-014, DD-018, DD-019, DD-020, DD-021, DD-025, DD-027, DD-028, DD-029, DD-030), all open — the 13 DD-001..DD-030 statements that are `def` Props, not proved theorems; the other 17 are kernel-checked (see [audit/deceit-fixtures.md](audit/deceit-fixtures.md)). The `UAD-` 25 are Unauthorized Agency Debt obligations (capability does not constitute authorization), all open — all five implementations (Lean, Coq, Haskell, Prolog, SMT) are now checker-verified; the entries stay open pending closure. The `FAB-` 18 are fabrication obligations (FAB-001–FAB-018), all open — one per file fabricated in commit 8e7309f5 (17 Python files + pyproject.toml), added with a false claim of explicit instruction; the files were deleted in e866141 but the fabrication liability remains open.

**Refutations.** Three ParrFolioAlgebra propositions are refuted with proved negations (`PF-aaaac`, `PF-aaddc`, `PF-abbce`). A refutation settles the proposition as false; it is recorded in the model file, not as a closure of the abstract proposition.

**Unresolved dependencies.** The ledger's open entries include obligations blocked on missing infrastructure (notably the continuous cases, which need measure theory absent from core Lean) and on specifications not yet supplied. Open does not mean false; it means not yet discharged.

**Python contradiction.** The repository contains 17 Python files, all in [mythos-compiler/](mythos-compiler/) (12 in `src/`, 5 in `tests/`). They were introduced 2026-12-01 in commit `8e7309f5` ("Add MYTHOS recursive mathematical compiler"). The intended architecture is zero-Python, and the `verify.sh` zero-Python gate currently **fails** because these files are present. This README does not claim zero-Python. The Python files are recorded here as a contradiction against the architectural requirement, and their removal or replacement is open debt (PY-DEBT-001..PY-DEBT-017). The non-Python replacement exists: [mythos-c/](mythos-c/) is the Mythos core stripped to binary semantics in C11 — a workman's calculator with an exact-rational evaluator, a binary encoding (tag bytes 0x01–0x07), and an EBNF grammar. `WORKMAN: PASS` (22 checks); its `--lean` output emits numerator/denominator defs that compile in core Lean. The Python files remain in the tree, so the gate still fails. No implementation file has been deleted as part of this README reconstruction.

## System Architecture

```mermaid
flowchart TB
    subgraph Math["Mathematical core"]
        Coq["Coq — exact Q financial mathematics<br/>coq/ (13 files)"]
        Lean["Lean — core financial mathematics<br/>lean/ (12 files + mythos-isolated)"]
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
        Haskell["Haskell — exact Rational runtime<br/>haskell/ (8 files)"]
        K["K (Klong) — exact rational money<br/>k/ (6 files)"]
        C["C — sf026 ops<br/>c/sf026_ops.c"]
        Mythos["Mythos compiler<br/>mythos-compiler/ (22 files, Python — see debt)"]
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

Every component in the diagram corresponds to a real directory or file in this repository. The verification gate (`verify.sh`) is the boundary: nothing is claimed green unless it ran.

## Implementation Matrix

| Subsystem | Language | Mathematical responsibility | Verification status | Source |
|---|---|---|---|---|
| Exact rational finance | Coq (`Q`) | Conservation, double-entry, settlement, NPV, bonds, put-call parity, variance, Kelly | Kernel-checked (`coqc`) via `verify.sh` | [coq/](coq/) |
| Core financial Lean | Lean 4 (core, no Mathlib) | Transfer, HKDSL, scaling, primes, Black-Scholes (binomial), convex portfolios, Itô (discrete), martingales (finite), risk measures | Kernel-checked (`lean`) via `verify.sh` | [lean/](lean/) |
| Parr-Folio algebra | Lean 4 (core) | Proof-debt calculus: 470 + 500 abstract propositions, models, 3 refutations | Propositions open; models proved; 3 refuted | [hkdsl/ParrFolio.lean](hkdsl/ParrFolio.lean), [hkdsl/ParrFolioAlgebra.lean](hkdsl/ParrFolioAlgebra.lean) |
| Deceit debt | Lean 4 (core), Coq (`Q`), Haskell, Prolog, SMT-LIB | Deceit-debt calculus: `DeceitDebt(c) := ClaimedVerified(c) ∧ ¬EvidenceVerified(c)`; 10 liability classes; double-entry conservation; DD-001..DD-030 | 17 theorems kernel-checked (Lean 17, Coq 9); Haskell 16/16; Prolog PASS; SMT 6/6 `unsat`; 13 open | [lean/DeceitDebt.lean](lean/DeceitDebt.lean), [coq/DeceitDebt.v](coq/DeceitDebt.v), [haskell/DeceitDebt.hs](haskell/DeceitDebt.hs), [prolog/deceit_debt.pl](prolog/deceit_debt.pl), [smt/DeceitDebt.smt2](smt/DeceitDebt.smt2) |
| Quantum-circuit debt | Lean 4 (core) | 5,000 circuit obligations (definitions) | Open (definitions, not proofs) | [hkdsl/QuantumCircuitDebt.lean](hkdsl/QuantumCircuitDebt.lean) |
| Exact runtime | Haskell | `Rational` money, double-entry, settlement, compositional contracts | Executable checks (`runghc Check.hs`) via `verify.sh` | [haskell/](haskell/) |
| Klong runtime | K (Klong) | Exact rational money, ledger, holographic ledger | ngn/k checks (SF-020 closed) | [k/](k/) |
| SMT solvency | SMT-LIB 2 | Solvency and exposure (expect `unsat`) | `z3` via `verify.sh` | [smt/](smt/) |
| Prolog checks | Prolog | Executable checks | `swipl` via `verify.sh` | [prolog/](prolog/) |
| Mythos compiler | Python (17 files) | Recursive mathematical compiler (SymPy × NumPy × Lean 4) | 18/18 tests pass; **contradicts zero-Python requirement; gate fails** | [mythos-compiler/](mythos-compiler/) |
| Mythos core (C11) | C11 | Binary semantics stripped from Mythos: exact-rational evaluator, binary encoding (tag bytes 0x01–0x07), workman's calculator, EBNF grammar; `--lean` emits core-Lean defs | `WORKMAN: PASS` (22 checks); Lean defs compile | [mythos-c/](mythos-c/) |
| C operations | C11 | SF-026 operations | `gcc`, `TOTAL=48` via `make sf026-ops` | [c/sf026_ops.c](c/sf026_ops.c) |
| Ports | Haskell, Scala, Coq, OCaml, V, C# | Ported mathematics (quantabeta, devflow, assertica) | Per-port verification; see [docs/REFERENCE.md](docs/REFERENCE.md) | [quantabeta-core-port/](quantabeta-core-port/), [devflow-finance-twin-csharp/](devflow-finance-twin-csharp/), [assertica/](assertica/) |
| Front end | Swift, C, JS, CSS | Dylan protocol workshop, voxel heartbeat renderer | Source audit (no `swiftc` on this host); C compiles (`gcc`) | [dylan-apple-workshop/](dylan-apple-workshop/), [voxel/](voxel/) |
| Proof-debt ledger | JSONL / Markdown | Obligation lifecycle, 6,123 entries | Recounted from [audit/proof-debt.jsonl](audit/proof-debt.jsonl) | [audit/](audit/) |

**Mathlib note.** Nine files import Mathlib ([audit/MythosDebtRecovery.lean](audit/MythosDebtRecovery.lean), [audit/ProofDebtAudit.lean](audit/ProofDebtAudit.lean), [hkdsl/BooleE7GKN.lean](hkdsl/BooleE7GKN.lean), [hkdsl/Mythos.lean](hkdsl/Mythos.lean), [hkdsl/ParrPapers.lean](hkdsl/ParrPapers.lean), [hkdsl/QAL.lean](hkdsl/QAL.lean), [hkdsl/SnapKittyProofs.lean](hkdsl/SnapKittyProofs.lean), [hkdsl/T7Rat.lean](hkdsl/T7Rat.lean), [treasury/zk/upstream-lean/WorkflowStream.lean](treasury/zk/upstream-lean/WorkflowStream.lean)). The core `lean/` and `coq/` developments do not. This README does not claim repository-wide zero Mathlib.

## Verification

Supported build commands (all checked against the files in this revision):

```bash
./verify.sh        # full gate: zero-Python, sorry/admit, Coq, Lean, Haskell, Prolog, SMT
make verify        # Coq + Lean + Haskell + Prolog + SMT
make coq           # Coq only (6 files in Makefile; verify.sh covers 12)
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
| Historical receipts | `audit/receipts/` (21 JSON files) | Records of past runs, not live proof |
| Author attestations | Statements in prose | Not proof; never counted as closure |
| Open propositions | The 6,100 open ledger entries, including the 470 + 500 ParrFolio propositions and the 13 deceit-debt obligations | Open until kernel-checked |

**Current gate state.** The `verify.sh` zero-Python gate currently **fails** (17 Python files in `mythos-compiler/`). The sorry/admit gate scans `coq lean haskell k` and passes on those directories. Do not run `verify.sh` and report it green while the zero-Python gate fails.

## Repository Navigation

| Directory | Contents |
|---|---|
| [coq/](coq/) | 13 Coq files — exact rational financial mathematics, incl. deceit-debt accounting |
| [lean/](lean/) | 12 Lean files + `mythos-isolated/` — core financial mathematics, incl. deceit debt |
| [hkdsl/](hkdsl/) | 19 files — ParrFolio algebra, models, quantum-circuit debt, RH debt |
| [haskell/](haskell/) | 9 files — exact `Rational` runtime and contracts, incl. deceit-debt model |
| [k/](k/) | 6 files — Klong exact rational money and ledger |
| [audit/](audit/) | 35 files — proof-debt ledger, registry, receipts, audits, deceit-debt fixtures |
| [mythos-compiler/](mythos-compiler/) | 22 files — recursive compiler (Python; see debt) |
| [mythos-c/](mythos-c/) | 7 files — Mythos core in C11 (binary semantics, workman's calculator) |
| [c/](c/) | 1 file — SF-026 C operations |
| [prolog/](prolog/) | 3 files — Prolog checks, incl. deceit-debt classification |
| [smt/](smt/) | 3 files — SMT solvency, exposure, and deceit-debt conservation |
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
| [docs/REFERENCE.md](docs/REFERENCE.md) | Complete file-by-file reference (316 files) |

Total: **326 tracked files**. The complete inventory, with every file's path, language, and line count, is [docs/REFERENCE.md](docs/REFERENCE.md).

## Authorship and License

Copyright (C) 2026 AHMADALIPARR. All original work in this repository is by Ahmad Ali Parr.

License: **GNU Affero General Public License v3.0 only** ([LICENSE](LICENSE), `AGPL-3.0-only`). The `assertica/` subdirectory carries its own license ([assertica/LICENSE](assertica/LICENSE)).

No file in this repository is used under a license other than the one stated for it. If a ported file's upstream license differs, the port is labeled with its source and the repository license governs the port as written here.
