<!--
  SOVEREIGN FINANCE · README.md
  SPDX-License-Identifier: AGPL-3.0-only
  Copyright (C) 2026 AHMADALIPARR
  Dual-licensed: GNU AGPL-3.0 (LICENSE) or the Sovereign Leviathan additional terms.
  Proof debt is a ledger for AI debt. No AI contributes except Ahmad and what he approves.
-->

# SOVEREIGN FINANCE

Exact arithmetic · Constructive mathematics · Financial computation · Algebraic modeling

Financial computation as machine-checked exact arithmetic. Rational money, conservation-checked ledgers, and a proof-debt ledger that records every obligation as data. No floats. No stochastic approximation as foundation.

[![License: AGPL v3](https://img.shields.io/badge/License-AGPL%20v3-blue.svg)](https://www.gnu.org/licenses/agpl-3.0)
[![Lean](https://img.shields.io/badge/Lean-4.19.0-blue)](https://leanprover.github.io/)
[![Coq](https://img.shields.io/badge/Coq-8.18+-blue)](https://coq.inria.fr/)
[![Haskell](https://img.shields.io/badge/Haskell-GHC-blue)](https://www.haskell.org/)

Live front end: https://ahmadaliparr.github.io/sovereign-finance/ (GitHub Pages; activation in progress at time of writing, checked 2026-12-01 — the page returns 404 until Pages is enabled).

The repository contains:

- Coq developments of the core finance identities over exact Q (conservation, double-entry, settlement, pricing, parity, variance, Kelly);
- Lean developments in core Lean only, no Mathlib (transfer, HKDSL, stochastic calculus, martingales, risk measures, SF-024–SF-026);
- Haskell contracts and checks over exact Rational;
- K (ngn/k) money, ledger and holographic modules with an executed transcript;
- the HKDSL / ParrFolio / QuantumCircuitDebt statement libraries and the proof-debt ledger (6,050 entries);
- the Mythos compiler, the voxel front end, and the Dylan Apple Workshop (Swift frame protocol + alpha mining);
- ports: partition/entropy across five languages, a C# twin, and a Haskell proof backend.

## Contents

- [1. Status at a glance](#1-status-at-a-glance)
- [2. Repository layout](#2-repository-layout)
- [3. Mathematical foundations](#3-mathematical-foundations)
- [4. Architecture](#4-architecture)
- [5. Coq developments (`coq/`)](#5-coq-developments-coq)
- [6. Lean developments (`lean/`)](#6-lean-developments-lean)
- [7. Haskell (`haskell/`)](#7-haskell-haskell)
- [8. K (`k/`)](#8-k-k)
- [9. HKDSL, ParrFolio, QuantumCircuitDebt (`hkdsl/`)](#9-hkdsl-parrfolio-quantumcircuitdebt-hkdsl)
- [10. Proof debt ledger (`audit/`)](#10-proof-debt-ledger-audit)
- [11. Mythos compiler (`mythos-compiler/`)](#11-mythos-compiler-mythos-compiler)
- [12. Front end (`voxel/` + `dylan-apple-workshop/`)](#12-front-end-voxel--dylan-apple-workshop)
- [13. Ports (`quantabeta-core-port/`, `devflow-finance-twin-csharp/`, `assertica/`)](#13-ports-quantabeta-core-port-devflow-finance-twin-csharp-assertica)
- [14. Build & verification](#14-build--verification)
- [15. Tests](#15-tests)
- [16. Known issues](#16-known-issues)
- [17. Limitations](#17-limitations)
- [18. Design philosophy](#18-design-philosophy)
- [19. Documentation index](#19-documentation-index)
- [20. License](#20-license)

## 1. Status at a glance

| Item | State | Evidence |
|---|---|---|
| Files | 311 tracked, 60,996 lines, 5,863,574 bytes | `git ls-files`, main `25833d7` |
| Proof debt | 6,050 total / 6,027 open / 23 closed | `audit/proof-debt.jsonl` |
| SF-020 (K ledger) | Closed | 38 checks PASS on Ahmad's ngn/k, exit 0; `k/sf-020-ngnk-transcript.txt` |
| SF-021 (Haskell contracts) | Closed | 37 checks PASS via `runghc`, exit 0; `haskell/CheckContracts.hs` |
| Coq (12 files) | Compiled by `verify.sh` | `coqc -Q coq SovereignFinance` |
| Lean (5 of 12 in gate) | Compiled by `verify.sh` | `lean lean/Transfer.lean`, `HKDSL.lean`, `SF024.lean`, `SF025.lean`, `SF026.lean` |
| Lean sorry in this repo | 0 | `audit/lean-sorry-probe-2026-12-01.md` |
| QuantumCircuitDebt | 5,000 open defs, compiles exit 0 | `hkdsl/QuantumCircuitDebt.lean`, core Lean v4.19.0 |
| Mythos compiler tests | 18/18 PASS | `mythos-compiler/tests/` |
| Voxel recall | Compiles, runs exit 0, 6 RECALL lines | `voxel/hb_octree_recall.c` |
| Dylan chain | Link 1 PASS, Link 2 PASS, Link 3 FAIL_GATE_3 | `dylan-apple-workshop/chain-link-*.md` |
| `verify.sh` zero-python gate | FAILS | `mythos-compiler/` contains `.py` files (see §16) |
| GitHub Pages | Activation in progress | https://ahmadaliparr.github.io/sovereign-finance/ returns 404 at time of writing |

## 2. Repository layout

311 files at `main` `25833d7`. Every path below is in the tree (`git ls-files`).

| Directory | Files | Contents |
|---|---|---|
| `coq/` | 12 | Machine-checked finance over exact Q |
| `lean/` | 12 | Core-Lean developments, no Mathlib |
| `haskell/` | 8 | Contracts and checks over exact Rational |
| `k/` | 6 | ngn/k money, ledger, holographic + SF-020 transcript |
| `hkdsl/` | 19 | ParrFolio, QAL, SnapKitty, Mythos, QuantumCircuitDebt |
| `audit/` | 33 | Proof-debt ledger, reports, receipts |
| `mythos-compiler/` | 22 | Python recursive mathematical compiler |
| `voxel/` | 4 | Heartbeat octree voxel recall + SSE streamer |
| `dylan-apple-workshop/` | 17 | Swift frame protocol, parser/extractor, alpha mining, chain contracts |
| `quantabeta-core-port/` | 93 | Partition + entropy across Coq, Haskell, OCaml, Scala, V |
| `devflow-finance-twin-csharp/` | 53 | C# twin (solution, bench, workflows) |
| `assertica/` | 8 | Haskell proof backend |
| `treasury/` | 3 | Treasury zk circuit + Lean bridge |
| `smt/` | 2 | Solvency, Exposure (both expect `unsat`) |
| `prolog/` | 2 | SnapKitty proofs, checks |
| `c/` | 1 | `sf026_ops.c` |
| `pq/` | 2 | Post-quantum twin |
| `imports/` | 2 | Devflow COBOL + SQL schema |
| `.github/workflows/` | 2 | devflow + quantabeta CI |
| Root | 10 | `LICENSE`, `Makefile`, `README.md`, `verify.sh`, `lean-toolchain`, 5 SVGs |


### 2.1 Complete file inventory (311 files)

Every tracked file in the tree, with language and line count. Binary files are marked `binary` (no meaningful line count).

| Path | Language | Lines |
|---|---|---:|
| `.github/workflows/devflow-finance-twin-csharp.yml` | YAML | 31 |
| `.github/workflows/quantabeta-core-port.yml` | YAML | 101 |
| `LICENSE` | License text | 661 |
| `Makefile` | Make | 44 |
| `README.md` | Markdown | 476 |
| `assertica/CONTRIBUTING.md` | Markdown | 674 |
| `assertica/LICENSE` | License text | 23 |
| `assertica/SECURITY.md` | Markdown | 560 |
| `assertica/assertica.cabal` | Cabal | 100 |
| `assertica/src/Assertica/Backend/CodeGen.hs` | Haskell | 262 |
| `assertica/src/Assertica/Backend/Emit.hs` | Haskell | 191 |
| `assertica/src/Assertica/Backend/ProofCompiler.hs` | Haskell | 217 |
| `assertica/src/Assertica/Backend/TermCompiler.hs` | Haskell | 214 |
| `audit/DEBT-LEDGER.md` | Markdown | 183 |
| `audit/HKDSL-MATHLIB-REPORT.md` | Markdown | 147 |
| `audit/MythosDebtRecovery.lean` | Lean 4 | 433 |
| `audit/ProofDebtAudit.lean` | Lean 4 | 158 |
| `audit/assumptions.jsonl` | JSONL | 6 |
| `audit/inventory.md` | Markdown | 96 |
| `audit/lean-line-audit-2026-11-30.md` | Markdown | 106 |
| `audit/lean-sorry-probe-2026-12-01.md` | Markdown | 68 |
| `audit/lean-vs-mathlib-2026-11-30.md` | Markdown | 98 |
| `audit/license-check.md` | Markdown | 38 |
| `audit/proof-debt.jsonl` | JSONL | 6050 |
| `audit/receipts/pf-lemmas.json` | JSON | 0 |
| `audit/receipts/qsum_app.json` | JSON | 0 |
| `audit/receipts/sf-004.json` | JSON | 0 |
| `audit/receipts/sf-006.json` | JSON | 0 |
| `audit/receipts/sf-009.json` | JSON | 0 |
| `audit/receipts/sf-010.json` | JSON | 0 |
| `audit/receipts/sf-011.json` | JSON | 0 |
| `audit/receipts/sf-012.json` | JSON | 0 |
| `audit/receipts/sf-013.json` | JSON | 0 |
| `audit/receipts/sf-014.json` | JSON | 0 |
| `audit/receipts/sf-023.json` | JSON | 0 |
| `audit/receipts/sf-024.json` | JSON | 0 |
| `audit/receipts/sf-025-parrpapers-mathlib.json` | JSON | 0 |
| `audit/receipts/sf-025-qal-mathlib.json` | JSON | 0 |
| `audit/receipts/sf-025.json` | JSON | 0 |
| `audit/receipts/sf-026-prolog-seal.json` | JSON | 0 |
| `audit/receipts/sf-026-refutations.json` | JSON | 109 |
| `audit/receipts/sf-026-snapkitty-mathlib.json` | JSON | 0 |
| `audit/receipts/sf-026.json` | JSON | 0 |
| `audit/receipts/sf-parrfolio-algebra.json` | JSON | 16 |
| `audit/receipts/sf-placeholder-carveout.json` | JSON | 0 |
| `audit/theorem-registry.jsonl` | JSONL | 160 |
| `c/sf026_ops.c` | C11 | 259 |
| `compound-growth.svg` | SVG | 12 |
| `coq/BondPricing.v` | Coq | 173 |
| `coq/CompoundInterest.v` | Coq | 142 |
| `coq/DoubleEntry.v` | Coq | 48 |
| `coq/HolographicLedger.v` | Coq | 344 |
| `coq/KellyCriterion.v` | Coq | 686 |
| `coq/LedgerConservation.v` | Coq | 66 |
| `coq/NetPresentValue.v` | Coq | 114 |
| `coq/NoArbitrage.v` | Coq | 41 |
| `coq/PortfolioVariance.v` | Coq | 635 |
| `coq/PutCallParity.v` | Coq | 147 |
| `coq/RoundingBounds.v` | Coq | 154 |
| `coq/Settlement.v` | Coq | 96 |
| `devflow-finance-twin-csharp/.github/workflows/dotnet.yml` | YAML | 18 |
| `devflow-finance-twin-csharp/.gitignore` | Gitignore | 4 |
| `devflow-finance-twin-csharp/DevflowFinanceTwin.sln` | Solution | 52 |
| `devflow-finance-twin-csharp/README.md` | Markdown | 122 |
| `devflow-finance-twin-csharp/bench/DevflowFinanceTwin.Bench/DevflowFinanceTwin.Bench.csproj` | C# project | 20 |
| `devflow-finance-twin-csharp/bench/DevflowFinanceTwin.Bench/Program.cs` | C# | 251 |
| `devflow-finance-twin-csharp/excluded/finance-csharp/LedgerGateway.cs` | C# | 175 |
| `devflow-finance-twin-csharp/excluded/finance-csharp/README.md` | Markdown | 22 |
| `devflow-finance-twin-csharp/excluded/finance-csharp/RtpRailAdapter.cs` | C# | 94 |
| `devflow-finance-twin-csharp/global.json` | JSON | 6 |
| `devflow-finance-twin-csharp/src/DevflowFinanceTwin.Cli/DevflowFinanceTwin.Cli.csproj` | C# project | 14 |
| `devflow-finance-twin-csharp/src/DevflowFinanceTwin.Cli/Program.cs` | C# | 189 |
| `devflow-finance-twin-csharp/src/DevflowFinanceTwin/AccountRegistry.cs` | C# | 66 |
| `devflow-finance-twin-csharp/src/DevflowFinanceTwin/BankSandbox.cs` | C# | 79 |
| `devflow-finance-twin-csharp/src/DevflowFinanceTwin/CryptographicAuditLayer.cs` | C# | 100 |
| `devflow-finance-twin-csharp/src/DevflowFinanceTwin/DevflowFinanceTwin.csproj` | C# project | 9 |
| `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Finance/Cobol/Achrtrn.cs` | C# | 228 |
| `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Finance/Cobol/LedgerPost.cs` | C# | 51 |
| `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Finance/Cobol/Ledgwycb.cs` | C# | 41 |
| `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Finance/Cobol/WormBridge.cs` | C# | 41 |
| `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Finance/Pli/TreasuryLedger.cs` | C# | 99 |
| `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Finance/Pli/TreasuryRecords.cs` | C# | 52 |
| `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Finance/Rpgle/EodDriver.cs` | C# | 92 |
| `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Finance/Rpgle/JsonExtractField.cs` | C# | 49 |
| `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Finance/Rpgle/LedgwyRpg.cs` | C# | 57 |
| `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Finance/Rpgle/LedrevSrv.cs` | C# | 231 |
| `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Finance/Scala/BuildSettings.cs` | C# | 24 |
| `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Finance/Scala/TreasuryPipeline.cs` | C# | 169 |
| `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Finance/Scala/TreasuryZio.cs` | C# | 172 |
| `devflow-finance-twin-csharp/src/DevflowFinanceTwin/FinanceTwinEngine.cs` | C# | 404 |
| `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Integration/NandAlu.cs` | C# | 131 |
| `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Integration/SystemPipeline.cs` | C# | 377 |
| `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Isa.cs` | C# | 38 |
| `devflow-finance-twin-csharp/src/DevflowFinanceTwin/LedgerReplay.cs` | C# | 25 |
| `devflow-finance-twin-csharp/src/DevflowFinanceTwin/NandDag.cs` | C# | 89 |
| `devflow-finance-twin-csharp/src/DevflowFinanceTwin/NandVm.cs` | C# | 87 |
| `devflow-finance-twin-csharp/src/DevflowFinanceTwin/PyJson.cs` | C# | 110 |
| `devflow-finance-twin-csharp/src/DevflowFinanceTwin/QuantumAbstractionLayer.cs` | C# | 87 |
| `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Sha256Compress.cs` | C# | 40 |
| `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Sovereign/Ledger/Event.cs` | C# | 394 |
| `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Sovereign/Ledger/Io.cs` | C# | 187 |
| `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Sovereign/Ledger/LedgerEngine.cs` | C# | 417 |
| `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Sovereign/Ledger/Serialization.cs` | C# | 226 |
| `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Wasm/RuntimeWat.cs` | C# | 204 |
| `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Wasm/WasmMemory.cs` | C# | 33 |
| `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Wasm/WormFrameWat.cs` | C# | 60 |
| `devflow-finance-twin-csharp/src/DevflowFinanceTwin/WormStorageEngine.cs` | C# | 286 |
| `devflow-finance-twin-csharp/tests/DevflowFinanceTwin.Tests/DevflowFinanceTwin.Tests.csproj` | C# project | 27 |
| `devflow-finance-twin-csharp/tests/DevflowFinanceTwin.Tests/EdgeTests.cs` | C# | 474 |
| `devflow-finance-twin-csharp/tests/DevflowFinanceTwin.Tests/FinanceAndWasmTests.cs` | C# | 127 |
| `devflow-finance-twin-csharp/tests/DevflowFinanceTwin.Tests/SovereignLedgerTests.cs` | C# | 332 |
| `devflow-finance-twin-csharp/tests/DevflowFinanceTwin.Tests/StackTests.cs` | C# | 370 |
| `devflow-finance-twin-csharp/tests/DevflowFinanceTwin.Tests/SystemPipelineTests.cs` | C# | 217 |
| `double-entry.svg` | SVG | 36 |
| `dylan-apple-workshop/AgentUIState.swift` | Swift | 83 |
| `dylan-apple-workshop/AppleRecreationView.swift` | Swift | 149 |
| `dylan-apple-workshop/CSSParser.swift` | Swift | 506 |
| `dylan-apple-workshop/DomTweaker.js` | JavaScript | 92 |
| `dylan-apple-workshop/DylanAlphaMining.swift` | Swift | 145 |
| `dylan-apple-workshop/DylanClient.swift` | Swift | 44 |
| `dylan-apple-workshop/DylanFrame.swift` | Swift | 91 |
| `dylan-apple-workshop/DylanOpHeld.swift` | Swift | 22 |
| `dylan-apple-workshop/HTMLParser.swift` | Swift | 427 |
| `dylan-apple-workshop/PatternExtractor.swift` | Swift | 399 |
| `dylan-apple-workshop/UORPrismSnapshot.swift` | Swift | 32 |
| `dylan-apple-workshop/chain-link-1-frame-contract.md` | Markdown | 55 |
| `dylan-apple-workshop/chain-link-2-mainactor-spring-hud.md` | Markdown | 45 |
| `dylan-apple-workshop/chain-link-3-metal-mtkview-120fps.md` | Markdown | 66 |
| `dylan-apple-workshop/dom-tweak.conf` | Config | 9 |
| `dylan-apple-workshop/mod_dom_tweak.c` | C11 | 107 |
| `dylan-apple-workshop/uor-prism-bg.css` | CSS | 53 |
| `entropy.svg` | SVG | 8 |
| `haskell/Check.hs` | Haskell | 148 |
| `haskell/CheckContracts.hs` | Haskell | 21 |
| `haskell/Contracts.hs` | Haskell | 306 |
| `haskell/Currency.hs` | Haskell | 13 |
| `haskell/HoloLedger.hs` | Haskell | 67 |
| `haskell/Ledger.hs` | Haskell | 25 |
| `haskell/SFOperators.hs` | Haskell | 148 |
| `haskell/Settlement.hs` | Haskell | 15 |
| `hkdsl/BooleE7GKN.lean` | Lean 4 | 263 |
| `hkdsl/L500_L510_Proofs.lean` | Lean 4 | 106 |
| `hkdsl/Mythos.lean` | Lean 4 | 384 |
| `hkdsl/Mythos14R.lean` | Lean 4 | 41 |
| `hkdsl/ParrFolio.lean` | Lean 4 | 902 |
| `hkdsl/ParrFolioAlgebra.lean` | Lean 4 | 1430 |
| `hkdsl/ParrFolioAlgebra.v` | Coq | 407 |
| `hkdsl/ParrFolioAlgebraModel.lean` | Lean 4 | 4019 |
| `hkdsl/ParrFolioModel.lean` | Lean 4 | 3787 |
| `hkdsl/ParrFolioPFInstance.lean` | Lean 4 | 326 |
| `hkdsl/ParrFolioTypeclass.lean` | Lean 4 | 279 |
| `hkdsl/ParrPapers.lean` | Lean 4 | 282 |
| `hkdsl/QAL.lean` | Lean 4 | 630 |
| `hkdsl/QuantumCircuitDebt.lean` | Lean 4 | 5055 |
| `hkdsl/ReadmeProofDebt.lean` | Lean 4 | 582 |
| `hkdsl/RiemannHypothesisDebt.lean` | Lean 4 | 117 |
| `hkdsl/SnapKittyProofs.lean` | Lean 4 | 242 |
| `hkdsl/T7Rat.lean` | Lean 4 | 18 |
| `hkdsl/snapkitty_proofs.pl` | Prolog | 188 |
| `imports/devflow/cobol/ACHRTRN.cbl` | COBOL | 394 |
| `imports/devflow/schema/schema-extended.sql` | SQL | 58 |
| `k/binary.k` | K (ngn/k) | 370 |
| `k/holographic.k` | K (ngn/k) | 44 |
| `k/ledger.k` | K (ngn/k) | 20 |
| `k/money.k` | K (ngn/k) | 36 |
| `k/sf-020-ngnk-checks.k` | K (ngn/k) | 66 |
| `k/sf-020-ngnk-transcript.txt` | Text | 172 |
| `lean-toolchain` | Toolchain pin | 1 |
| `lean/BlackScholes.lean` | Lean 4 | 143 |
| `lean/ConvexPortfolio.lean` | Lean 4 | 224 |
| `lean/Evolve.lean` | Lean 4 | 25 |
| `lean/HKDSL.lean` | Lean 4 | 377 |
| `lean/ItoCalculus.lean` | Lean 4 | 479 |
| `lean/Martingale.lean` | Lean 4 | 628 |
| `lean/RiskMeasures.lean` | Lean 4 | 405 |
| `lean/SF024.lean` | Lean 4 | 26 |
| `lean/SF025.lean` | Lean 4 | 185 |
| `lean/SF026.lean` | Lean 4 | 930 |
| `lean/Transfer.lean` | Lean 4 | 17 |
| `lean/mythos-isolated/MythosCryptanalysis_HoleProof.lean` | Lean 4 | 170 |
| `mythos-compiler/lean/corpus/AlgebraIdentities.lean` | Lean 4 | 15 |
| `mythos-compiler/lean/corpus/PolynomialFamilies.lean` | Lean 4 | 18 |
| `mythos-compiler/lean/corpus/RationalChecks.lean` | Lean 4 | 9 |
| `mythos-compiler/lean/synthesized/MythosSynthesized.lean` | Lean 4 | 36 |
| `mythos-compiler/pyproject.toml` | TOML | 17 |
| `mythos-compiler/src/__init__.py` | Python | 1 |
| `mythos-compiler/src/admission.py` | Python | 128 |
| `mythos-compiler/src/checkpoint_store.py` | Python | 124 |
| `mythos-compiler/src/compiler.py` | Python | 245 |
| `mythos-compiler/src/dependency_graph.py` | Python | 127 |
| `mythos-compiler/src/kernel_verifier.py` | Python | 111 |
| `mythos-compiler/src/lean_codegen.py` | Python | 100 |
| `mythos-compiler/src/lean_parser.py` | Python | 297 |
| `mythos-compiler/src/numerical_engine.py` | Python | 279 |
| `mythos-compiler/src/recursive_lemmas.py` | Python | 294 |
| `mythos-compiler/src/semantic_compressor.py` | Python | 160 |
| `mythos-compiler/src/symbolic_engine.py` | Python | 515 |
| `mythos-compiler/tests/test_admission.py` | Python | 71 |
| `mythos-compiler/tests/test_numerical_engine.py` | Python | 54 |
| `mythos-compiler/tests/test_recursive_lemmas.py` | Python | 86 |
| `mythos-compiler/tests/test_semantic_compressor.py` | Python | 42 |
| `mythos-compiler/tests/test_symbolic_engine.py` | Python | 58 |
| `portfolio-variance.svg` | SVG | 8 |
| `pq/Makefile` | Make | 11 |
| `pq/pq_twin.c` | C11 | 74 |
| `prolog/checks.pl` | Prolog | 96 |
| `prolog/snapkitty_proofs.pl` | Prolog | 202 |
| `quantabeta-core-port/.gitignore` | Gitignore | 16 |
| `quantabeta-core-port/README.md` | Markdown | 86 |
| `quantabeta-core-port/coq/Backtest.v` | Coq | 81 |
| `quantabeta-core-port/coq/EntropyBridge.v` | Coq | 59 |
| `quantabeta-core-port/coq/FactorSynthesis.v` | Coq | 73 |
| `quantabeta-core-port/coq/Features.v` | Coq | 88 |
| `quantabeta-core-port/coq/Hecke.v` | Coq | 64 |
| `quantabeta-core-port/coq/InvariantSearch.v` | Coq | 157 |
| `quantabeta-core-port/coq/Main.v` | Coq | 13 |
| `quantabeta-core-port/coq/Makefile` | Make | 19 |
| `quantabeta-core-port/coq/Mpfr.v` | Coq | 94 |
| `quantabeta-core-port/coq/Partition.v` | Coq | 36 |
| `quantabeta-core-port/coq/QBStr.v` | Coq | 46 |
| `quantabeta-core-port/coq/QSeries.v` | Coq | 73 |
| `quantabeta-core-port/coq/Sha256.v` | Coq | 91 |
| `quantabeta-core-port/coq/Tests.v` | Coq | 134 |
| `quantabeta-core-port/coq/TrueEntropy.v` | Coq | 78 |
| `quantabeta-core-port/coq/Validation.v` | Coq | 128 |
| `quantabeta-core-port/coq/VerifiedEntropy.v` | Coq | 94 |
| `quantabeta-core-port/coq/Worm.v` | Coq | 102 |
| `quantabeta-core-port/haskell/app/Main.hs` | Haskell | 12 |
| `quantabeta-core-port/haskell/cabal.project` | Cabal | 2 |
| `quantabeta-core-port/haskell/quantabeta-core-port.cabal` | Cabal | 54 |
| `quantabeta-core-port/haskell/src/Logic/EntropyBridge.hs` | Haskell | 60 |
| `quantabeta-core-port/haskell/src/Logic/FactorSynthesis.hs` | Haskell | 80 |
| `quantabeta-core-port/haskell/src/QuantaBeta/Core/Backtest.hs` | Haskell | 102 |
| `quantabeta-core-port/haskell/src/QuantaBeta/Core/Features.hs` | Haskell | 95 |
| `quantabeta-core-port/haskell/src/QuantaBeta/Core/RustFmt.hs` | Haskell | 40 |
| `quantabeta-core-port/haskell/src/QuantaBeta/Core/Worm.hs` | Haskell | 87 |
| `quantabeta-core-port/haskell/src/Quantabeta/InvariantSearch.hs` | Haskell | 106 |
| `quantabeta-core-port/haskell/src/Quantabeta/Validation.hs` | Haskell | 45 |
| `quantabeta-core-port/haskell/src/RamanujanOps/Hecke.hs` | Haskell | 73 |
| `quantabeta-core-port/haskell/src/RamanujanOps/Partition.hs` | Haskell | 29 |
| `quantabeta-core-port/haskell/src/RamanujanOps/QSeries.hs` | Haskell | 50 |
| `quantabeta-core-port/haskell/src/TrueEntropy.hs` | Haskell | 69 |
| `quantabeta-core-port/haskell/src/TrueEntropy/Mpfr.hs` | Haskell | 99 |
| `quantabeta-core-port/haskell/src/Verified/Entropy.hs` | Haskell | 113 |
| `quantabeta-core-port/haskell/src/Verified/Entropy_checked.hs` | Haskell | 114 |
| `quantabeta-core-port/haskell/test/Main.hs` | Haskell | 102 |
| `quantabeta-core-port/ocaml/Makefile` | Make | 24 |
| `quantabeta-core-port/ocaml/backtest.ml` | OCaml | 70 |
| `quantabeta-core-port/ocaml/bigint.ml` | OCaml | 275 |
| `quantabeta-core-port/ocaml/entropy_bridge.ml` | OCaml | 48 |
| `quantabeta-core-port/ocaml/factor_synthesis.ml` | OCaml | 50 |
| `quantabeta-core-port/ocaml/features.ml` | OCaml | 76 |
| `quantabeta-core-port/ocaml/hecke.ml` | OCaml | 43 |
| `quantabeta-core-port/ocaml/invariant_search.ml` | OCaml | 101 |
| `quantabeta-core-port/ocaml/main.ml` | OCaml | 7 |
| `quantabeta-core-port/ocaml/mpfr.ml` | OCaml | 86 |
| `quantabeta-core-port/ocaml/partition.ml` | OCaml | 28 |
| `quantabeta-core-port/ocaml/qseries.ml` | OCaml | 50 |
| `quantabeta-core-port/ocaml/rational.ml` | OCaml | 42 |
| `quantabeta-core-port/ocaml/sha256.ml` | OCaml | 61 |
| `quantabeta-core-port/ocaml/test_main.ml` | OCaml | 86 |
| `quantabeta-core-port/ocaml/true_entropy.ml` | OCaml | 53 |
| `quantabeta-core-port/ocaml/validation.ml` | OCaml | 29 |
| `quantabeta-core-port/ocaml/verified_entropy.ml` | OCaml | 68 |
| `quantabeta-core-port/ocaml/worm.ml` | OCaml | 55 |
| `quantabeta-core-port/scala/project.scala` | Scala | 5 |
| `quantabeta-core-port/scala/src/Backtest.scala` | Scala | 68 |
| `quantabeta-core-port/scala/src/EntropyBridge.scala` | Scala | 45 |
| `quantabeta-core-port/scala/src/FactorSynthesis.scala` | Scala | 62 |
| `quantabeta-core-port/scala/src/Features.scala` | Scala | 78 |
| `quantabeta-core-port/scala/src/Hecke.scala` | Scala | 52 |
| `quantabeta-core-port/scala/src/InvariantSearch.scala` | Scala | 98 |
| `quantabeta-core-port/scala/src/Main.scala` | Scala | 9 |
| `quantabeta-core-port/scala/src/Mpfr.scala` | Scala | 89 |
| `quantabeta-core-port/scala/src/Partition.scala` | Scala | 25 |
| `quantabeta-core-port/scala/src/QSeries.scala` | Scala | 56 |
| `quantabeta-core-port/scala/src/Rational.scala` | Scala | 39 |
| `quantabeta-core-port/scala/src/RustFmt.scala` | Scala | 14 |
| `quantabeta-core-port/scala/src/TrueEntropy.scala` | Scala | 58 |
| `quantabeta-core-port/scala/src/Validation.scala` | Scala | 38 |
| `quantabeta-core-port/scala/src/VerifiedEntropy.scala` | Scala | 71 |
| `quantabeta-core-port/scala/src/Worm.scala` | Scala | 60 |
| `quantabeta-core-port/scala/test/QuantaBetaSuite.test.scala` | Scala test | 87 |
| `quantabeta-core-port/v/main.v` | Coq | 9 |
| `quantabeta-core-port/v/quantabeta/backtest.v` | Coq | 113 |
| `quantabeta-core-port/v/quantabeta/entropy_bridge.v` | Coq | 87 |
| `quantabeta-core-port/v/quantabeta/factor_synthesis.v` | Coq | 85 |
| `quantabeta-core-port/v/quantabeta/features.v` | Coq | 114 |
| `quantabeta-core-port/v/quantabeta/hecke.v` | Coq | 75 |
| `quantabeta-core-port/v/quantabeta/invariant_search.v` | Coq | 190 |
| `quantabeta-core-port/v/quantabeta/mpfr.v` | Coq | 158 |
| `quantabeta-core-port/v/quantabeta/partition.v` | Coq | 33 |
| `quantabeta-core-port/v/quantabeta/qseries.v` | Coq | 72 |
| `quantabeta-core-port/v/quantabeta/quantabeta_test.v` | Coq | 135 |
| `quantabeta-core-port/v/quantabeta/rational.v` | Coq | 114 |
| `quantabeta-core-port/v/quantabeta/true_entropy.v` | Coq | 81 |
| `quantabeta-core-port/v/quantabeta/validation.v` | Coq | 62 |
| `quantabeta-core-port/v/quantabeta/verified_entropy.v` | Coq | 107 |
| `quantabeta-core-port/v/quantabeta/worm.v` | Coq | 88 |
| `quantabeta-core-port/v/v.mod` | V module | 7 |
| `rational-operations.svg` | SVG | 39 |
| `smt/Exposure.smt2` | SMT-LIB 2 | 15 |
| `smt/Solvency.smt2` | SMT-LIB 2 | 22 |
| `treasury/zk/circuits/unlambda_circuit.circom` | Circom | 941 |
| `treasury/zk/upstream-lean/BridgeCorrectness.lean` | Lean 4 | 263 |
| `treasury/zk/upstream-lean/WorkflowStream.lean` | Lean 4 | 209 |
| `verify.sh` | Shell | 60 |
| `voxel/ecg-waveform.jpg` | JPEG | binary |
| `voxel/hb_octree_recall.c` | C11 | 62 |
| `voxel/hb_sse_streamer.c` | C11 | 240 |
| `voxel/octree-diagram.jpg` | JPEG | binary |

## 3. Mathematical foundations

Money is exact rational arithmetic. No floats anywhere in the finance core.

| Identity | Statement | File |
|---|---|---|
| Conservation | `V(B') = V(B)` | `coq/LedgerConservation.v`, `coq/DoubleEntry.v` |
| Transfer | `T(a,b,x) = (a-x, b+x)` | `lean/Transfer.lean` |
| Compound interest | `A_n = P(1+r)^n` | `coq/CompoundInterest.v` |
| Discounted value | `PV = Σ C_t d^t`, `d = 1/(1+r)` | `coq/NetPresentValue.v` |
| Bond pricing | `B = Σ C/(1+y)^t + F/(1+y)^n` | `coq/BondPricing.v` |
| Put-call parity | `C_T - P_T = S_T - K` | `coq/PutCallParity.v`, `coq/NoArbitrage.v` |
| Portfolio variance | `V(w) = wᵀΣw` | `coq/PortfolioVariance.v` |
| Kelly fraction | `f* = (bp-q)/b` | `coq/KellyCriterion.v` |
| Holographic ledger | `O = S + U` | `coq/HolographicLedger.v` |
| Rounding | Q `+`, `-`, `×` then `÷` introduce zero rounding error | `coq/RoundingBounds.v` |

The rational representation separates mathematical value from decimal presentation. Quantities retain their algebraic relationships through a sequence of calculations before conversion into a currency-specific presentation. Normalization is by GCD with sign on the denominator.

## 4. Architecture

Four layers, each independently checkable:

- **Carriers.** Exact Q (Coq, Haskell, K), Int (Lean transfer), finite discrete spaces (Lean stochastic calculus). No floats in the finance core.
- **Conservation.** Every transfer, settlement batch, journal and sub-ledger preserves its total. A balanced transaction sums to zero; a ledger of balanced transactions sums to zero.
- **Proof debt.** Every obligation is a record in `audit/proof-debt.jsonl` with an id, a status and a file. Open debt is data, not prose. Nothing closes by attestation — only by a kernel-checked proof with zero `sorry`/`Admitted` and no unverified axioms in `#print axioms`.
- **Front end.** The voxel recall renderer and the Dylan Apple Workshop. The front end is a Muse link / GitHub Pages page, not HTML in this repo's source tree except as the Pages export. C and Swift go on GitHub; HTML never does, unless Pages is used.

## 5. Coq developments (`coq/`)

12 files. Compiled by `verify.sh` with `coqc -Q coq SovereignFinance`. No `sorry`/`admit`/`Admitted`/`Axiom` in any of them (gate).

### 5.1 `coq/LedgerConservation.v` — transfer conservation and no-overdraft

A transfer of `x` from one account to another preserves the aggregate `V(B)`. No-overdraft: a transfer that would take an account negative is not admitted.

### 5.2 `coq/DoubleEntry.v` — a balanced transaction sums to zero

A balanced transaction sums to zero; a ledger of balanced transactions sums to zero. Amounts are exact Q.

### 5.3 `coq/HolographicLedger.v` — double-entry ledger for proof debt

A double-entry ledger for Reimann-Operator proof debt, built on the sovereign-finance Q machinery. Any sub-ledger of balanced transactions satisfies the same conservation as the whole (`O = S + U`).

### 5.4 `coq/Settlement.v` — a batch of settlement steps conserves the total

One step moves `x` from the first account to the second (transfer). A batch of steps conserves the total.

### 5.5 `coq/RoundingBounds.v` — exactness

Q addition, subtraction and multiplication-by-then-division introduce zero rounding error. There is no rounding in Q. A cents-rounding bound (floor to 1/100 with error < 1/100) is open proof debt, not proved here.

### 5.6 `coq/NoArbitrage.v` — FX round-trip and put-call parity identities over Q

These are identities, not market claims: if the FX product is 1, a round trip returns the starting amount; if C is defined by parity, `C - P` equals the discounted forward.

### 5.7 `coq/CompoundInterest.v` — compound interest over exact Q (SF-010)

A balance compounds by `a_{n+1} = a_n * (1 + r)`; the closed form is `a * (1 + r)^n`. The power is a nat-recursive `qpow`, with a proved bridge to the stdlib `Qpower`.

### 5.8 `coq/NetPresentValue.v` — net present value over exact Q (SF-011)

NPV is the finite sum of discounted cash flows: a flow `(t, cf)` contributes `cf / (1 + r)^t`. The empty sum is zero; NPV adds over concatenated flow lists.

### 5.9 `coq/BondPricing.v` — coupon-bond pricing over exact Q (SF-012)

A bond paying coupon C at each of n periods and principal F at maturity is worth the sum of the discounted coupons plus the discounted principal. The geometric closed form is proved.

### 5.10 `coq/PutCallParity.v` — discounted European put-call parity over Q (SF-009)

The bare identity `C - P = S - K*d` is proved in `NoArbitrage.v`; this file supplies the model: what the discount factor `d` is, why it is the inverse of compounding, and the payoff replication argument.

### 5.11 `coq/PortfolioVariance.v` — covariance expansion and portfolio variance over exact Q (SF-013)

Assets are functions `X i s` (asset i, state s) over a finite list of states; expectation is the uniform finite mean. Covariance expands; portfolio variance is `wᵀΣw`.

### 5.12 `coq/KellyCriterion.v` — Kelly criterion over exact Q and over R (SF-014)

A gamble pays `b:1` with probability `p` and loses the stake with probability `q = 1 - p`. The Kelly fraction `f* = (b*p - q)/b` is the unconstrained optimum of the log-growth objective.

## 6. Lean developments (`lean/`)

12 files. Core Lean only, no Mathlib (`lean-toolchain` is `leanprover/lean4:v4.19.0`). `verify.sh` compiles 5 of them (see §14); the other 7 are not in the gate.

### 6.1 `lean/Transfer.lean` — transfer conservation and no-overdraft over Int (17 lines)

Transfer conservation and no-overdraft over Int. In the `verify.sh` gate.

### 6.2 `lean/HKDSL.lean` — Ahmad's handwritten HK-DSL mathematics, T1–T8, validity, NAND kernel (377 lines)

Handwritten HK-DSL mathematics (T1–T8, validity, NAND kernel). In the `verify.sh` gate.

### 6.3 `lean/SF024.lean` — T7 rational identity, SF-024 (26 lines)

T7 rational identity (SF-024). In the `verify.sh` gate.

### 6.4 `lean/SF025.lean` — QAL + ParrPapers provable fragments, SF-025 (185 lines)

QAL + ParrPapers provable fragments (SF-025). In the `verify.sh` gate. The 7 QAL `True`-placeholder claims are open proof debt (see §16).

### 6.5 `lean/SF026.lean` — Mythos + SnapKittyProofs + BooleE7GKN provable fragments, SF-026 (930 lines)

Mythos + SnapKittyProofs + BooleE7GKN provable fragments (SF-026). In the `verify.sh` gate. 63 theorems, `#print axioms` shows standard axioms only (propext, Quot.sound, Classical.choice, Lean.ofReduceBool), no `sorryAx`.

### 6.6 `lean/BlackScholes.lean` — Black-Scholes pricing assumptions and the one-period binomial model (143 lines)

Black-Scholes pricing assumptions and the one-period binomial model, in core Lean only. Not in the `verify.sh` gate.

### 6.7 `lean/ConvexPortfolio.lean` — convex portfolio admissibility on a finite space (224 lines)

Convex portfolio admissibility on a finite space, in core Lean only. Not in the `verify.sh` gate.

### 6.8 `lean/Evolve.lean` — state-transition iteration and invariant preservation (25 lines)

State-transition iteration and invariant preservation. Not in the `verify.sh` gate.

### 6.9 `lean/ItoCalculus.lean` — discrete stochastic integration and a discrete Itô formula (479 lines)

Discrete stochastic integration and a discrete Itô formula, in core Lean only. Not in the `verify.sh` gate.

### 6.10 `lean/Martingale.lean` — finite probability, filtrations, conditional expectation, discrete martingales (628 lines)

Finite probability, filtrations, conditional expectation, and discrete martingales, in core Lean only. Not in the `verify.sh` gate.

### 6.11 `lean/RiskMeasures.lean` — monetary and coherent risk measures on a finite space (405 lines)

Monetary and coherent risk measures on a finite space, in core Lean only. Not in the `verify.sh` gate.

### 6.12 `lean/mythos-isolated/MythosCryptanalysis_HoleProof.lean` — Mythos cryptanalysis hole proof (isolated)

Mythos cryptanalysis hole proof, kept isolated under `lean/mythos-isolated/`. Not in the `verify.sh` gate.

## 7. Haskell (`haskell/`)

8 files. Exact Rational throughout. No floats.

### 7.1 `haskell/Currency.hs` — exact money as Rational (13 lines)

Exact money as Rational. No floats.

### 7.2 `haskell/Ledger.hs` — double-entry (25 lines)

A transaction is balanced iff its amounts sum to zero; a ledger of balanced transactions sums to zero.

### 7.3 `haskell/Settlement.hs` — settlement conserves the total (15 lines)

A batch of settlement steps conserves the total.

### 7.4 `haskell/HoloLedger.hs` — the holographic ledger (67 lines)

Any sub-ledger of balanced transactions sums to zero; proof-debt accounting in exact Rational.

### 7.5 `haskell/Contracts.hs` — compositional financial contracts over exact Rational (306 lines)

Compositional financial contracts over exact Rational. SF-021 closed against this file (37 checks, see §1).

### 7.6 `haskell/CheckContracts.hs` — executable checks of the SF-021 contract properties (21 lines)

Executable checks of the SF-021 contract properties over exact Rational. Run with `runghc CheckContracts.hs`. 37 checks PASS.

### 7.7 `haskell/Check.hs` — executable checks of the tranche-1 statements over exact Rational (148 lines)

Executable checks of the tranche-1 statements over exact Rational. Run with `runghc haskell/Check.hs`. Run by `verify.sh`.

### 7.8 `haskell/SFOperators.hs` — computational operators for SF-024–SF-026 (148 lines)

Computational operators for SF-024–SF-026.

## 8. K (`k/`)

6 files. Host is ngn/k. Persistent bytes are big-endian, not host endianness.

### 8.1 `k/money.k` — exact rational money (Q) in KCL (36 lines)

Exact rational money (Q) in KCL (ngn/k).

### 8.2 `k/ledger.k` — double-entry and settlement in KCL (20 lines)

Double-entry and settlement in KCL (ngn/k).

### 8.3 `k/holographic.k` — the holographic ledger in KCL (44 lines)

The holographic ledger in KCL (ngn/k).

### 8.4 `k/binary.k` — canonical big-endian binary contract, KSB+ layer 0 (370 lines)

Canonical big-endian binary contract. Host int64 has no null distinct from -2^63; 0N is that bit pattern.

### 8.5 `k/sf-020-ngnk-checks.k` — executable ngn/k checks for money/ledger/holographic (66 lines)

Executable ngn/k checks for money/ledger/holographic. SF-020 closed against this file (38 checks, see §1).

### 8.6 `k/sf-020-ngnk-transcript.txt` — SF-020 ngn/k execution transcript (172 lines)

SF-020 ngn/k execution transcript (Ahmad's own ngn/k, `/workspace/bin/k`, 2026-11-30 16:33:35 PST): 38 named checks PASS, "SF-020: PASS", exit 0.

## 9. HKDSL, ParrFolio, QuantumCircuitDebt (`hkdsl/`)

19 files, 19,058 lines. Statement libraries and open debt. An `axiom`, a `sorry`, or a claim stored as data proves nothing; these files record statements as `def` Props, not proofs.

### 9.1 `hkdsl/ParrFolio.lean` — 470 ParrFolio statements as `def` Props (902 lines)

470 lemmas recorded as `def` Prop statements, not proved. Compiles core Lean v4.19.0 exit 0, zero `sorry`. Uses `axiom PF: Type` + `List PF → Prop` predicates (axioms introduce vocabulary only, prove nothing). Ledger: 470 PF entries, all open.

### 9.2 `hkdsl/ParrFolioAlgebra.lean` — 500 ParrFolioAlgebra statements as `def` Props (1,430 lines)

The 500 ParrFabricationDebt statements as `def` Props (open debt). Compiles exit 0, 0 errors, 0 warnings, 0 theorems, 0 `sorry`. The earlier trivial-model version (500 theorems proved in a trivial model) was carved out; the trivial model is gone.

### 9.3 `hkdsl/ParrFolioAlgebra.v` — Coq/Rocq spec (407 lines)

Coq/Rocq spec. `coqc` 8.18.0 exit 0, 11 lemmas all Qed, 0 `Axiom` commands, 0 `Admitted` commands. Caveat: all 11 lemmas depend on the file's 71 Parameters + 49 Hypotheses.

### 9.4 `hkdsl/QuantumCircuitDebt.lean` — 5,000 quantum-circuit obligations (5,055 lines)

5,000 open defs `QC_Debt_000001`..`005000`. `inductive` QCDebtKind (8 kinds) + QCBlocker (5) + `structure QCObligation` with `discharged: Bool` (false = open). Circuits generated recursively (gate, or seq/par of two subcircuits). Zero axiom declarations, zero `sorry`, zero theorems. Core Lean v4.19.0 exit 0, 0 errors, 0 warnings. Tranche 1 of the 800-million-line directive; the per-file Lean stack limit is ~5,000 defs.

### 9.5 `hkdsl/ParrFolioModel.lean` / `hkdsl/ParrFolioAlgebraModel.lean` — models (3,787 / 4,019 lines)

ParrFolio and ParrFolioAlgebra models. The trivial model was carved out of `ParrFolioAlgebra.lean`; these model files are the model side.

### 9.6 `hkdsl/QAL.lean` / `hkdsl/ParrPapers.lean` / `hkdsl/Mythos.lean` / `hkdsl/SnapKittyProofs.lean` / `hkdsl/BooleE7GKN.lean` — QAL, ParrPapers, Mythos, SnapKitty, Boole

QAL (630 lines), ParrPapers (282), Mythos (384), SnapKittyProofs (242), BooleE7GKN (263). Provable fragments live in `lean/SF025.lean` and `lean/SF026.lean`; the 7 QAL `True`-placeholder claims and the SnapKitty/Boole refutations are open debt (see §16).

### 9.7 `hkdsl/ReadmeProofDebt.lean` / `hkdsl/ParrFolioTypeclass.lean` / `hkdsl/ParrFolioPFInstance.lean` / `hkdsl/T7Rat.lean` / `hkdsl/Mythos14R.lean` / `hkdsl/L500_L510_Proofs.lean` / `hkdsl/RiemannHypothesisDebt.lean` / `hkdsl/snapkitty_proofs.pl`

README proof debt (582 lines), ParrFolio typeclass (279), ParrFolio PF instance (326), T7 rational (18), Mythos14R (41), L500/L510 proofs (106), Riemann-hypothesis debt (117), SnapKitty Prolog proofs (188). The Riemann-hypothesis debt file records the RH family (50 RH-DEBT entries in the ledger).

## 10. Proof debt ledger (`audit/`)

33 files. The ledger is the record. Nothing closes by attestation.

### 10.1 `audit/proof-debt.jsonl` — the ledger (6,050 entries)

The ledger. 6,050 total / 6,027 open / 23 closed. Compact JSON, one entry per line (`{"id":"SF-021",...}`). Open by prefix: SF 7, PF 470, README 500, RH 50, QC 5,000. A Python `json.dumps` rewrite with default separators reformats the whole file — edit only the target line, re-serializing with `separators=(',', ':')` and `ensure_ascii=False`.

### 10.2 `audit/DEBT-LEDGER.md` — the ledger in prose

The ledger rendered as a document, with totals matching `proof-debt.jsonl`.

### 10.3 `audit/theorem-registry.jsonl` / `audit/assumptions.jsonl` — registry and assumptions

Theorem registry and assumptions, as JSONL. Assumptions are recorded, not hidden.

### 10.4 `audit/lean-sorry-probe-2026-12-01.md` — Lean sorry probe (68 lines)

Probed 119 Lean files (standalone 33, Reimann-Operator 86). Real `sorry` terms: 3, real `admit`: 0. Standalone 33/33 closed. The 3 sorries are all in Reimann-Operator (`lean/RiemannDiracOperator.lean:99,151`, `research/red-functor/apd-64/failure-modes/GradingSimpStall.lean:23`).

### 10.5 `audit/receipts/` — verification receipts (21 JSON files)

Receipts for SF-004, SF-006, SF-009–SF-014, SF-023–SF-026, ParrFolio lemmas, ParrFolioAlgebra, the placeholder carve-out, `qsum_app`, and the SF-025/SF-026 Mathlib/Prolog seals and refutations. Each receipt names its file, toolchain, verification command, exit code and SHA-256.

### 10.6 `audit/HKDSL-MATHLIB-REPORT.md` / `audit/lean-vs-mathlib-2026-11-30.md` / `audit/lean-line-audit-2026-11-30.md` / `audit/license-check.md` / `audit/inventory.md`

HKDSL-vs-Mathlib report, Lean-vs-Mathlib comparison, Lean line audit, license check (AGPLv3 only), and the repository inventory.

### 10.7 `audit/MythosDebtRecovery.lean` / `audit/ProofDebtAudit.lean`

Mythos debt recovery and the proof-debt audit, in Lean.

## 11. Mythos compiler (`mythos-compiler/`)

22 files. Python. Tests 18/18 PASS, exit 0. **The `verify.sh` zero-python gate FAILS because these `.py` files are present** (see §16). Added by explicit instruction; the gate was not disabled.

### 11.1 `mythos-compiler/pyproject.toml` — project metadata

Project metadata. The project wants sympy>=1.13, numpy>=2.0; the tests ran on host sympy 1.12 / numpy 1.26.4.

### 11.2 `mythos-compiler/src/__init__.py` — package init

MYTHOS: SymPy x NumPy x Lean 4 Recursive Mathematical Compiler.

### 11.3 `mythos-compiler/src/admission.py` — strict frontend admission barrier

Strict frontend admission barrier for verified mathematical artifacts.

### 11.4 `mythos-compiler/src/checkpoint_store.py` — checkpointing and resumption

Resource-aware checkpointing, canonical JSONL serialization, and resumption state.

### 11.5 `mythos-compiler/src/compiler.py` — 15-state recursive compiler orchestrator

MYTHOS 15-state recursive mathematical compiler orchestrator.

### 11.6 `mythos-compiler/src/dependency_graph.py` — dependency graph

Dependency graph construction, Tarjan cycle detection, and topological ordering.

### 11.7 `mythos-compiler/src/kernel_verifier.py` — Lean 4 backend verification

Lean 4 backend capability discovery and authentic kernel verification.

### 11.8 `mythos-compiler/src/lean_codegen.py` — Lean 4 code generator

Lean 4 structured code generator without `sorry`, `admit`, or ungrounded axioms.

### 11.9 `mythos-compiler/src/lean_parser.py` — Lean 4 source acquisition

Recursive Lean 4 source acquisition, SHA-256 hashing, declaration parsing, and dependency extraction.

### 11.10 `mythos-compiler/src/numerical_engine.py` — numerical evaluation

NumPy numerical evaluation, matrix verification, and deterministic counterexample search.

### 11.11 `mythos-compiler/src/recursive_lemmas.py` — recursive lemma compiler

Recursive lemma compiler with memoization, cycle detection, and decreasing measure.

### 11.12 `mythos-compiler/src/semantic_compressor.py` — semantic compression

Semantic compression: generalize theorem families and map every original proposition.

### 11.13 `mythos-compiler/src/symbolic_engine.py` — symbolic synthesis

SymPy-based symbolic synthesis, normalization, and residual verification engine.

### 11.14 `mythos-compiler/tests/` — 5 test suites, 18/18 PASS

`test_admission.py`, `test_numerical_engine.py`, `test_recursive_lemmas.py`, `test_semantic_compressor.py`, `test_symbolic_engine.py`. 18/18 PASS, exit 0.

### 11.15 `mythos-compiler/lean/corpus/` + `mythos-compiler/lean/synthesized/` — Lean corpus and output

`AlgebraIdentities.lean`, `PolynomialFamilies.lean`, `RationalChecks.lean`, and the synthesized `MythosSynthesized.lean`. The corpus files are as pasted (`false_freshman_dream` is intentionally false; the synthesized file is a generated snapshot).

## 12. Front end (`voxel/` + `dylan-apple-workshop/`)

No HTML on GitHub. The front end is a Muse link / GitHub Pages page. C and Swift go on GitHub; HTML never does, unless Pages is used. Live front end: https://ahmadaliparr.github.io/sovereign-finance/ (activation in progress, see §1).

### 12.1 `voxel/hb_octree_recall.c` — heartbeat voxel recall (C11)

Heartbeat voxel recall. Synthesizes voxels on a 32×32×32 grid, prints `RECALL` lines (step, amp, voxel, trit, key). Compiles with `gcc -O3 -std=c11`, runs exit 0, 6 RECALL lines.

### 12.2 `voxel/hb_sse_streamer.c` — SSE streamer (C11, POSIX)

Zero-dependency C11 POSIX HTTP/1.1 SSE streamer. Binds `127.0.0.1:8088`, serves `/events` as `text/event-stream`, broadcasts each JSONL beat from `hb_octree_recall`. Compiles with `gcc -O3 -std=c11 -pthread`.

Run order:

```
gcc -O3 -std=c11 voxel/hb_octree_recall.c -o hb_octree_recall
gcc -O3 -std=c11 -pthread voxel/hb_sse_streamer.c -o hb_sse_streamer
./hb_sse_streamer 8088 ./hb_octree_recall
```

### 12.3 `voxel/octree-diagram.jpg` / `voxel/ecg-waveform.jpg` — diagrams

Octree diagram (1320×711) and ECG waveform (1320×893).

### 12.4 `dylan-apple-workshop/` — Dylan Apple Workshop (17 files)

Swift frame protocol, parser/extractor, UOR Prism snapshot, DOM tweaking, alpha mining, and the enforcement-chain contracts. License header on the Dylan files: `SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001`.

#### 12.4.1 `dylan-apple-workshop/DylanFrame.swift` — frame, pruned to 4 opcodes (3,410 bytes)

Frame, pruned to exactly 4 opcodes: `0x01` hello, `0x0A` updateAvatarPos, `0x0F` congestion, `0x11` retireAgent. Magic `DYLA` (0x44 0x59 0x4C 0x41), 16-byte agentID, 26-byte header, CRC-32 big-endian. `decode` rejects bad magic, short data, CRC mismatch.

#### 12.4.2 `dylan-apple-workshop/DylanOpHeld.swift` — 5 held opcodes, out of the frame buffer (1,033 bytes)

The 5 removed opcodes, saved and HELD: `0x0B` setTitle, `0x0C` setAgentCount, `0x0D` drawWindowFrame, `0x0E` synthesizeGlass, `0x10` spawnAgent. They are not part of the frame pipeline. Re-admitting any of them requires expanding the chain's allowed set and re-running Link 1.

#### 12.4.3 `dylan-apple-workshop/AgentUIState.swift` — @MainActor HUD state (3,607 bytes)

`@MainActor` struct with `avatarTarget`, `canvasOpacity`, `windowTitle`, `activeAgentsCount`, and the agentID → node 0..2 registry (register on hello, max 3; lookup on updateAvatarPos/congestion; release on retireAgent). `apply(frame)` handles all 4 opcodes. Congestion throttles `canvasOpacity` (level 0 → 1.0, 255 → 0.4).

#### 12.4.4 `dylan-apple-workshop/DylanClient.swift` — BEAM client (1,304 bytes)

BEAM client. Builds frames, including `congestion(_:)` (1-byte level payload, CRC-checked on decode).

#### 12.4.5 `dylan-apple-workshop/AppleRecreationView.swift` — Apple recreation view (5,032 bytes)

Apple recreation view. MTKView, 65,536 particles, 120 fps, `bgra8Unorm`, `.hudWindow` behind-window glass, @MainActor spring state (response 0.35, damping 0.86).

#### 12.4.6 `dylan-apple-workshop/DylanAlphaMining.swift` — financial alpha mining on the opcodes (6,300 bytes)

Alpha is excess return over a benchmark, as an exact rational (Int64 numerator/denominator, denominator != 0). No floats. Uses only the 4 gated opcodes: `0x01` hello (register a mining agent, max 3 nodes), `0x0A` updateAvatarPos (report alpha, 16-byte payload = numerator + denominator, Int64 big-endian), `0x0F` congestion (shed the lowest-alpha report), `0x11` retireAgent (retire, alpha <= 0). Held `0x10` spawnAgent is NOT used. **Hard rule: never reintroduce Float/Double, 0x10, or 0x0B–0x0E into this file.**

#### 12.4.7 `dylan-apple-workshop/PatternExtractor.swift` / `CSSParser.swift` / `HTMLParser.swift` — parser and extractor

Pattern extractor (14,926 bytes), CSS parser (14,202 bytes), HTML parser (12,566 bytes). Two fixes, both verified by test: the CSS hex pattern is longest-first with a lookahead (`#([0-9a-fA-F]{8}|[0-9a-fA-F]{6}|[0-9a-fA-F]{3})(?![0-9a-fA-F])`), and the DOM style-block end-tag uses an 8-character substring to match `</style>`.

#### 12.4.8 `dylan-apple-workshop/UORPrismSnapshot.swift` / `uor-prism-bg.css` — UOR Prism snapshot

UOR Prism snapshot (1,058 bytes): Codable struct of the parsed UOR Foundation / Prism SDK screenshot (org, SDK v0.4 beta, headline, subheadline, TRY AGENT SKILL, CLI `npx prism-code@latest init`, 501(c)(3) stewardship). Background CSS (1,083 bytes): `#050608`, sticky 2px rainbow spectral line, lower-right radial cyan/blue glow.

#### 12.4.9 `dylan-apple-workshop/DomTweaker.js` / `mod_dom_tweak.c` / `dom-tweak.conf` — DOM tweaking

DOM rules engine + MutationObserver (2,490 bytes, exposes `window.DomTweaker`). Apache output-filter module (3,446 bytes, `DOM_TWEAK_INJECT`, directives `DomTweakEnabled`/`DomTweakScriptUrl`/`DomTweakRulesJson`). Apache config (323 bytes, `Directory /var/www/html`, filter on `text/html`, one h1 rule). Apache was not installed on the host; the `apxs` build was stopped by Ahmad's order and is not done.

#### 12.4.10 `dylan-apple-workshop/chain-link-1-frame-contract.md` — Link 1, PASS

Frame Contract Table for the 4 allowed opcodes, plus the 5 REJECTs (now superseded — the 5 opcodes were stripped and the contract rewritten to PASS, zero REJECT).

#### 12.4.11 `dylan-apple-workshop/chain-link-2-mainactor-spring-hud.md` — Link 2, PASS

@MainActor state, spring 0.35/0.86 at both sites, `.hudWindow` + behind-window blending, all 4 opcode bindings concrete.

#### 12.4.12 `dylan-apple-workshop/chain-link-3-metal-mtkview-120fps.md` — Link 3, FAIL_GATE_3

HALT. Rules 1 and 4 pass (65,536 buffer, `bgra8Unorm`, 120 fps, zero TODO, zero external deps). Rules 2 and 3 fail: `AvatarRenderer.draw()` only presents the drawable — it never reads `state.avatarTarget`, never writes the particles buffer, never dispatches a compute or render pass, and there is no congestion frame-step/sub-step shedding in the render path. Link 4 did not run. Unblocking needs new Metal implementation (a compute kernel writing `avatarTarget` into the 65,536-particle buffer + congestion shed keeping frame time inside 8.333 ms).

## 13. Ports (`quantabeta-core-port/`, `devflow-finance-twin-csharp/`, `assertica/`)

### 13.1 `quantabeta-core-port/` — partition + entropy, five languages (93 files)

Ports of [SNAPKITTYWEST/quantabeta-core](https://github.com/SNAPKITTYWEST/quantabeta-core) (Rust crates, `haskell/`, `lean/`, `logic/`) to Haskell, Scala, Coq, OCaml and V. Source: `quantabeta-core-port/README.md`. Every module below is ported to every language; the Coq header names the Rust/Lean/Prolog source it ports.

Build / test per language (from `quantabeta-core-port/README.md`): Haskell `cabal build all --enable-tests && cabal test all` (GHC 9.6, Cabal); Scala `scala-cli test .` (Scala 3.3, JDK only, munit); Coq `make` (Coq 8.20, stdlib only, checks every proof and Example); OCaml `make all && make test` (compiler + bundled `unix`); V `v test quantabeta` (V 0.5.2, vlib only). CI: `.github/workflows/quantabeta-core-port.yml`, scoped to this folder.

#### 13.1.1 Partition — Ramanujan partition congruences (port of `crates/ramanujan-ops/src/partition.rs`)

- `quantabeta-core-port/coq/Partition.v` (36 lines) — `p(5k+4) = 0 (mod 5)`, `p(7k+5) = 0 (mod 7)`, proved as `verify_5_spec` / `verify_7_spec`.
- `quantabeta-core-port/haskell/src/RamanujanOps/Partition.hs` (29 lines)
- `quantabeta-core-port/ocaml/partition.ml` (28 lines)
- `quantabeta-core-port/scala/src/Partition.scala` (25 lines)
- `quantabeta-core-port/v/quantabeta/partition.v` (33 lines)

#### 13.1.2 Hecke — Hecke operators on q-expansions (port of `crates/ramanujan-ops/src/hecke.rs`)

- `quantabeta-core-port/coq/Hecke.v` (64 lines) — Hecke operators `T_n` on q-expansions, exact Z coefficients.
- `quantabeta-core-port/haskell/src/RamanujanOps/Hecke.hs` (73 lines)
- `quantabeta-core-port/ocaml/hecke.ml` (43 lines)
- `quantabeta-core-port/scala/src/Hecke.scala` (52 lines)
- `quantabeta-core-port/v/quantabeta/hecke.v` (75 lines)

#### 13.1.3 QSeries — q-series and Rogers-Ramanujan identities (port of `crates/ramanujan-ops/src/qseries.rs`)

- `quantabeta-core-port/coq/QSeries.v` (73 lines) — q-series and Rogers-Ramanujan identities, exact rational arithmetic (Q, kept reduced).
- `quantabeta-core-port/haskell/src/RamanujanOps/QSeries.hs` (50 lines)
- `quantabeta-core-port/ocaml/qseries.ml` (50 lines)
- `quantabeta-core-port/scala/src/QSeries.scala` (56 lines)
- `quantabeta-core-port/v/quantabeta/qseries.v` (72 lines)

#### 13.1.4 Features — symbolic feature algebra, Layer 1 (port of `crates/quantabeta-core/src/features.rs`)

- `quantabeta-core-port/coq/Features.v` (88 lines) — Layer 1: symbolic feature algebra, exact Z / Q arithmetic.
- `quantabeta-core-port/haskell/src/QuantaBeta/Core/Features.hs` (95 lines)
- `quantabeta-core-port/ocaml/features.ml` (76 lines)
- `quantabeta-core-port/scala/src/Features.scala` (78 lines)
- `quantabeta-core-port/v/quantabeta/features.v` (114 lines)

#### 13.1.5 Backtest — deterministic backtest engine, Layer 4 (port of `crates/quantabeta-core/src/backtest.rs`)

- `quantabeta-core-port/coq/Backtest.v` (81 lines) — Layer 4: deterministic backtest engine, integer ticks, Lamport logical clock.
- `quantabeta-core-port/haskell/src/QuantaBeta/Core/Backtest.hs` (102 lines)
- `quantabeta-core-port/ocaml/backtest.ml` (70 lines)
- `quantabeta-core-port/scala/src/Backtest.scala` (68 lines)
- `quantabeta-core-port/v/quantabeta/backtest.v` (113 lines)

#### 13.1.6 Worm — Bifrost WORM factor registry, Layer 6 (port of `crates/quantabeta-core/src/worm.rs`)

- `quantabeta-core-port/coq/Worm.v` (102 lines) — Layer 6: Bifrost WORM factor registry, SHA-256 chain. Coq has no wall clock, so the UNIX timestamp is an argument.
- `quantabeta-core-port/haskell/src/QuantaBeta/Core/Worm.hs` (87 lines)
- `quantabeta-core-port/ocaml/worm.ml` (55 lines)
- `quantabeta-core-port/scala/src/Worm.scala` (60 lines)
- `quantabeta-core-port/v/quantabeta/worm.v` (88 lines)

#### 13.1.7 TrueEntropy — Shannon entropy (port of `crates/true-entropy/src/lib.rs`)

- `quantabeta-core-port/coq/TrueEntropy.v` (78 lines) — `H(P) = log2(N) - (1/N) * sum(c_i * log2(c_i))` at `prec_bits` with MPFR-style rounding. Results are `option` only because `Mpfr.log2` carries a bounded Ziv loop.
- `quantabeta-core-port/haskell/src/TrueEntropy.hs` (69 lines)
- `quantabeta-core-port/ocaml/true_entropy.ml` (53 lines)
- `quantabeta-core-port/scala/src/TrueEntropy.scala` (58 lines)
- `quantabeta-core-port/v/quantabeta/true_entropy.v` (81 lines)

#### 13.1.8 VerifiedEntropy — symbolic entropy (port of `haskell/src/Verified/Entropy.hs`)

- `quantabeta-core-port/coq/VerifiedEntropy.v` (94 lines) — symbolic entropy, rational log intervals, WORM serialization, partition numbers. `option` where the source raises an error or does not terminate.
- `quantabeta-core-port/haskell/src/Verified/Entropy.hs` (113 lines) — kept byte-for-byte; does not compile (`Data.List` does not export `toList`).
- `quantabeta-core-port/haskell/src/Verified/Entropy_checked.hs` (114 lines) — the build uses this; it imports `toList` from `Data.Foldable`.
- `quantabeta-core-port/ocaml/verified_entropy.ml` (68 lines)
- `quantabeta-core-port/scala/src/VerifiedEntropy.scala` (71 lines)
- `quantabeta-core-port/v/quantabeta/verified_entropy.v` (107 lines)

#### 13.1.9 Mpfr — MPFR-style binary floating point (port of `crates/true-entropy`, `rug::Float`)

- `quantabeta-core-port/coq/Mpfr.v` (94 lines) — values are exact rationals representable in `p` significand bits; each operation is computed exactly then rounded once. `log2` is correctly rounded (Ziv loop).
- `quantabeta-core-port/haskell/src/TrueEntropy/Mpfr.hs` (99 lines)
- `quantabeta-core-port/ocaml/mpfr.ml` (86 lines)
- `quantabeta-core-port/scala/src/Mpfr.scala` (89 lines)
- `quantabeta-core-port/v/quantabeta/mpfr.v` (158 lines)

#### 13.1.10 EntropyBridge — entropy bridge (port of `logic/entropy.pl`)

- `quantabeta-core-port/coq/EntropyBridge.v` (59 lines) — `bifrost_call(rust_entropy, ...)` is served by the TrueEntropy port at 256 bits. `ledge_audit/2` and `get_time/1` have no counterpart here.
- `quantabeta-core-port/haskell/src/Logic/EntropyBridge.hs` (60 lines)
- `quantabeta-core-port/ocaml/entropy_bridge.ml` (48 lines)
- `quantabeta-core-port/scala/src/EntropyBridge.scala` (45 lines)
- `quantabeta-core-port/v/quantabeta/entropy_bridge.v` (87 lines)

#### 13.1.11 FactorSynthesis — factor synthesis, Layer 3 (port of `logic/factor_synthesis.pl`)

- `quantabeta-core-port/coq/FactorSynthesis.v` (73 lines) — Layer 3: factor synthesis. The DCG `rust_feature//1` is used in the generation direction. `term_hash/2` is SWI-Prolog's internal term hash, so the factor carries the hash as an argument.
- `quantabeta-core-port/haskell/src/Logic/FactorSynthesis.hs` (80 lines)
- `quantabeta-core-port/ocaml/factor_synthesis.ml` (50 lines)
- `quantabeta-core-port/scala/src/FactorSynthesis.scala` (62 lines)
- `quantabeta-core-port/v/quantabeta/factor_synthesis.v` (85 lines)

#### 13.1.12 InvariantSearch — arithmetic invariant search, Layer 2 (port of `haskell/src/Quantabeta/InvariantSearch.hs`)

- `quantabeta-core-port/coq/InvariantSearch.v` (157 lines) — Layer 2: arithmetic invariant search. Haskell `Int` -> `Z`; `Rational` -> `Q`; `Double` -> Coq primitive float. `option` where the source raises an error.
- `quantabeta-core-port/haskell/src/Quantabeta/InvariantSearch.hs` (106 lines)
- `quantabeta-core-port/ocaml/invariant_search.ml` (101 lines)
- `quantabeta-core-port/scala/src/InvariantSearch.scala` (98 lines)
- `quantabeta-core-port/v/quantabeta/invariant_search.v` (190 lines)

#### 13.1.13 Validation — formal validation, Layer 5 (port of `lean/Quantabeta/Validation.lean`)

- `quantabeta-core-port/coq/Validation.v` (128 lines) — Layer 5: formal validation. Coq stdlib only (the source imports Mathlib). The source's `axiom ramanujan_partition_congruence_5` is replaced by a proof for `k <= 50` with real partition numbers; `axiom deligne_hecke_bound` is false as stated and `deligne_hecke_bound_false` proves its negation; `theorem trivially_robust_increasing` is false as stated and `trivially_robust_increasing_false` proves its negation.
- `quantabeta-core-port/haskell/src/Quantabeta/Validation.hs` (45 lines)
- `quantabeta-core-port/ocaml/validation.ml` (29 lines)
- `quantabeta-core-port/scala/src/Validation.scala` (38 lines)
- `quantabeta-core-port/v/quantabeta/validation.v` (62 lines)

#### 13.1.14 Main — entry point (port of `crates/quantabeta-backtest/src/main.rs`)

- `quantabeta-core-port/coq/Main.v` (13 lines) — Coq has no executable entry point; the two lines `main` prints are kept as a value.
- `quantabeta-core-port/haskell/app/Main.hs` (12 lines)
- `quantabeta-core-port/ocaml/main.ml` (7 lines)
- `quantabeta-core-port/scala/src/Main.scala` (9 lines)
- `quantabeta-core-port/v/main.v` (9 lines)

#### 13.1.15 Tests — every source test ported to every language

- `quantabeta-core-port/coq/Tests.v` (134 lines) — ports of the `#[cfg(test)]` modules, the plunit tests, and `phi_approx_property`, as Coq Examples checked by `coqc`.
- `quantabeta-core-port/haskell/test/Main.hs` (102 lines, tasty)
- `quantabeta-core-port/ocaml/test_main.ml` (86 lines)
- `quantabeta-core-port/scala/test/QuantaBetaSuite.test.scala` (87 lines, munit)
- `quantabeta-core-port/v/quantabeta/quantabeta_test.v` (135 lines)

#### 13.1.16 Support — strings, hashing, big integers, rationals

- `quantabeta-core-port/coq/QBStr.v` (46 lines) — decimal rendering of Z / Q (`rug` Display) and string helpers, Coq stdlib only.
- `quantabeta-core-port/coq/Sha256.v` (91 lines) — SHA-256 (FIPS 180-4) over the bytes of a Coq string, lowercase hex output, stdlib only.
- `quantabeta-core-port/haskell/src/QuantaBeta/Core/RustFmt.hs` (40 lines)
- `quantabeta-core-port/ocaml/bigint.ml` (275 lines)
- `quantabeta-core-port/ocaml/rational.ml` (42 lines)
- `quantabeta-core-port/ocaml/sha256.ml` (61 lines)
- `quantabeta-core-port/scala/src/Rational.scala` (39 lines)
- `quantabeta-core-port/scala/src/RustFmt.scala` (14 lines)
- `quantabeta-core-port/v/quantabeta/rational.v` (114 lines)

#### 13.1.17 Build and docs

- `quantabeta-core-port/README.md` (86 lines) — the port's own README (what is ported, number model, behaviour kept as written, not ported).
- `quantabeta-core-port/.gitignore` (16 lines)
- `quantabeta-core-port/coq/Makefile` (19 lines)
- `quantabeta-core-port/ocaml/Makefile` (24 lines)
- `quantabeta-core-port/haskell/cabal.project` (2 lines)
- `quantabeta-core-port/haskell/quantabeta-core-port.cabal` (54 lines)
- `quantabeta-core-port/scala/project.scala` (5 lines)
- `quantabeta-core-port/v/v.mod` (7 lines)

Behaviour kept as written (from `quantabeta-core-port/README.md`): `logic/entropy.pl` `partition_numbers/2` reads `nth0(I - Penta, Acc)` from an accumulator that is newest-first, so it does not return the partition numbers for `N >= 3`; the ports compute what the clauses compute. Where the source panics, raises or does not terminate, the Haskell, Scala, OCaml and V ports raise an error; the Coq port returns `None`.

### 13.2 `devflow-finance-twin-csharp/` — C# twin (53 files)

C# port of the finance-twin sources from `SNAPKITTYWEST/devflow-finance-twin`. A .NET 8 class library, a console CLI/sandbox, and an xUnit test project. Source: `devflow-finance-twin-csharp/README.md`. Build and test (requires the .NET 8 SDK): `dotnet build -m:1`, `dotnet test -m:1`. CI: `.github/workflows/devflow-finance-twin-csharp.yml`.

#### 13.2.1 Root

- `devflow-finance-twin-csharp/DevflowFinanceTwin.sln` (52 lines)
- `devflow-finance-twin-csharp/README.md` (122 lines)
- `devflow-finance-twin-csharp/global.json` (6 lines)
- `devflow-finance-twin-csharp/.gitignore` (4 lines)
- `devflow-finance-twin-csharp/.github/workflows/dotnet.yml` (18 lines)

#### 13.2.2 Finance twin core

- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/FinanceTwinEngine.cs` (404 lines) — `FinanceTwinEngine` / `Money` / `RateLimiter`: `CREATE_ACCOUNT`, `POST_TRANSACTION`, `CREATE_INVOICE`, `RECORD_PAYMENT`, `CREATE_OBLIGATION`, `APPROVE_TRANSACTION`, `REJECT_TRANSACTION`, `REVERSE_TRANSACTION`. Money is quantized to 4 decimal places with `MidpointRounding.ToEven`.
- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/AccountRegistry.cs` (66 lines)
- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/BankSandbox.cs` (79 lines) — treasury/customer sample posted through the engine.
- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/CryptographicAuditLayer.cs` (100 lines) — SHA-256 decision seals and chain verification.
- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/WormStorageEngine.cs` (286 lines) — append-only JSONL SHA-256 prev-hash chain.
- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/QuantumAbstractionLayer.cs` (87 lines) — SHA3-256 entropy, QAOA-style weight adjustment, random bytes, hashing.
- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Sha256Compress.cs` (40 lines)
- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/LedgerReplay.cs` (25 lines)
- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/NandDag.cs` (89 lines)
- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/NandVm.cs` (87 lines)
- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Isa.cs` (38 lines)
- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/PyJson.cs` (110 lines)
- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/DevflowFinanceTwin.csproj` (9 lines)

#### 13.2.3 Finance / Cobol

- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Finance/Cobol/Achrtrn.cs` (228 lines)
- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Finance/Cobol/LedgerPost.cs` (51 lines)
- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Finance/Cobol/Ledgwycb.cs` (41 lines)
- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Finance/Cobol/WormBridge.cs` (41 lines)

#### 13.2.4 Finance / Pli

- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Finance/Pli/TreasuryLedger.cs` (99 lines)
- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Finance/Pli/TreasuryRecords.cs` (52 lines)

#### 13.2.5 Finance / Rpgle

- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Finance/Rpgle/EodDriver.cs` (92 lines)
- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Finance/Rpgle/JsonExtractField.cs` (49 lines)
- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Finance/Rpgle/LedgwyRpg.cs` (57 lines)
- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Finance/Rpgle/LedrevSrv.cs` (231 lines)

#### 13.2.6 Finance / Scala

- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Finance/Scala/BuildSettings.cs` (24 lines)
- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Finance/Scala/TreasuryPipeline.cs` (169 lines)
- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Finance/Scala/TreasuryZio.cs` (172 lines)

#### 13.2.7 Integration

- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Integration/NandAlu.cs` (131 lines)
- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Integration/SystemPipeline.cs` (377 lines)

#### 13.2.8 Sovereign / Ledger

- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Sovereign/Ledger/Event.cs` (394 lines)
- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Sovereign/Ledger/Io.cs` (187 lines)
- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Sovereign/Ledger/LedgerEngine.cs` (417 lines)
- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Sovereign/Ledger/Serialization.cs` (226 lines)

#### 13.2.9 Wasm

- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Wasm/RuntimeWat.cs` (204 lines)
- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Wasm/WasmMemory.cs` (33 lines)
- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Wasm/WormFrameWat.cs` (60 lines)

#### 13.2.10 CLI

- `devflow-finance-twin-csharp/src/DevflowFinanceTwin.Cli/Program.cs` (189 lines)
- `devflow-finance-twin-csharp/src/DevflowFinanceTwin.Cli/DevflowFinanceTwin.Cli.csproj` (14 lines)

#### 13.2.11 Bench

- `devflow-finance-twin-csharp/bench/DevflowFinanceTwin.Bench/Program.cs` (251 lines)
- `devflow-finance-twin-csharp/bench/DevflowFinanceTwin.Bench/DevflowFinanceTwin.Bench.csproj` (20 lines)

#### 13.2.12 Tests (xUnit)

- `devflow-finance-twin-csharp/tests/DevflowFinanceTwin.Tests/EdgeTests.cs` (474 lines)
- `devflow-finance-twin-csharp/tests/DevflowFinanceTwin.Tests/FinanceAndWasmTests.cs` (127 lines)
- `devflow-finance-twin-csharp/tests/DevflowFinanceTwin.Tests/SovereignLedgerTests.cs` (332 lines)
- `devflow-finance-twin-csharp/tests/DevflowFinanceTwin.Tests/StackTests.cs` (370 lines)
- `devflow-finance-twin-csharp/tests/DevflowFinanceTwin.Tests/SystemPipelineTests.cs` (217 lines)
- `devflow-finance-twin-csharp/tests/DevflowFinanceTwin.Tests/DevflowFinanceTwin.Tests.csproj` (27 lines)

#### 13.2.13 Excluded

- `devflow-finance-twin-csharp/excluded/finance-csharp/LedgerGateway.cs` (175 lines)
- `devflow-finance-twin-csharp/excluded/finance-csharp/RtpRailAdapter.cs` (94 lines)
- `devflow-finance-twin-csharp/excluded/finance-csharp/README.md` (22 lines)

### 13.3 `assertica/` — Haskell proof backend (8 files)

- `assertica/assertica.cabal` (100 lines)
- `assertica/CONTRIBUTING.md` (674 lines)
- `assertica/SECURITY.md` (560 lines)
- `assertica/LICENSE` (23 lines)
- `assertica/src/Assertica/Backend/CodeGen.hs` (262 lines)
- `assertica/src/Assertica/Backend/Emit.hs` (191 lines)
- `assertica/src/Assertica/Backend/ProofCompiler.hs` (217 lines)
- `assertica/src/Assertica/Backend/TermCompiler.hs` (214 lines)

The `port/assertica` branch holds 12 files / 4,796 lines not in `main` (Core modules + `TypeCompiler.hs`); it is not merged and not deleted.

## 14. Build & verification

### 14.1 `verify.sh` — tranche-1 gate (60 lines)

```
./verify.sh
```

Steps, in order: zero-python gate (fails if any `.py` file exists — currently FAILS, see §16); sorry/admit gate over `coq/`, `lean/`, `haskell/`, `k/` (greps `sorry|admit|Admitted|Axiom`, ignoring `OPEN`); Coq (12 files, `coqc -Q coq SovereignFinance`); Lean (5 files); Haskell (`runghc Check.hs`); Prolog (`swipl -s checks.pl -g run_checks -t halt`); SMT (`z3` on both files, each must return exactly `unsat`); then it prints the open/closed obligation counts from `audit/proof-debt.jsonl`. Exit 0 only if every step passes. Nothing is claimed green unless it ran.

### 14.2 `Makefile` — targets (44 lines)

`make verify` (coq + lean + haskell + prolog + smt), `make coq`, `make lean`, `make haskell`, `make prolog`, `make smt`, `make clean` (removes `coq/*.vo`, `*.vos`, `*.vok`, `*.glob`, aux files), `make sf026-ops` (compiles `c/sf026_ops.c` with `gcc -O2 -Wall -Wextra -Werror`, runs it, expects `TOTAL=48`, `MLDSA_SLHDSA_AVAILABLE=0`, `FULL_ADMISSION=0`, `DENIAL_PRESERVES_STATE=1`, `SF026_PQ_OK=1`).

### 14.3 `lean-toolchain` — Lean pin (1 line)

`leanprover/lean4:v4.19.0`. Use the direct lean binary (e.g. `~/.elan/toolchains/leanprover--lean4---v4.19.0/bin/lean`), not `lake env lean` (hangs on env setup). `lean`/`lake` are not on PATH by default.

### 14.4 Toolchain prerequisites

Coq 8.18+, GHC (`runghc` at `~/.ghcup/bin/runghc`, GHC 9.4.7), ngn/k (for `k/sf-020-ngnk-checks.k`), z3 4.8.12, swipl 9.0.4, gcc. Swift does not compile on this host (no `swiftc` on Linux); Swift verification is source audit only.

## 15. Tests

### 15.1 `prolog/checks.pl` — Prolog checks

Prolog checks, run by `verify.sh` (`swipl -s checks.pl -g run_checks -t halt`).

### 15.2 `prolog/snapkitty_proofs.pl` — SnapKitty Prolog proofs

SnapKitty Prolog proofs. The rules `thermal_window_ordered/2` and `five_pass/1` call undefined predicates and the `prime_seal_32` fact states a false pasted value; all three are recorded as KNOWN-BROKEN in `prolog/checks.pl`, not repaired.

### 15.3 `smt/Solvency.smt2` / `smt/Exposure.smt2` — SMT constraints

Solvency and Exposure constraints. Each must return exactly `unsat` under z3.

### 15.4 `c/sf026_ops.c` — SF-026 operations (C)

SF-026 operations in C. Built by `make sf026-ops` (see §14.2).

### 15.5 `pq/Makefile` / `pq/pq_twin.c` — post-quantum twin

Post-quantum twin (Makefile + C). `MLDSA_SLHDSA_AVAILABLE=0` in the `sf026-ops` output (see §14.2).

### 15.6 `treasury/zk/` — treasury zk

`treasury/zk/circuits/unlambda_circuit.circom`, `treasury/zk/upstream-lean/BridgeCorrectness.lean`, `treasury/zk/upstream-lean/WorkflowStream.lean`.

### 15.7 `.github/workflows/` — CI

`devflow-finance-twin-csharp.yml` and `quantabeta-core-port.yml`. There is no root CI workflow for the Coq/Lean/Haskell/K core; `verify.sh` is the gate, run locally.

## 16. Known issues

- **`verify.sh` zero-python gate FAILS.** `mythos-compiler/` contains `.py` files. Added by explicit instruction; the gate was not disabled. The gate and the tree disagree.
- **Lean gate covers 5 of 12 `lean/` files.** `BlackScholes.lean`, `ItoCalculus.lean`, `Martingale.lean`, `ConvexPortfolio.lean`, `RiskMeasures.lean`, `Evolve.lean` and `lean/mythos-isolated/MythosCryptanalysis_HoleProof.lean` are not compiled by `verify.sh`.
- **Dylan Link 3 FAIL_GATE_3.** `AvatarRenderer.draw()` never reads `state.avatarTarget`, never writes the 65,536-particle buffer, never dispatches a compute or render pass, and there is no congestion frame-step shedding. Needs new Metal implementation. Link 4 did not run.
- **SF-026 Prolog defects.** `thermal_window/2` shape ambiguous, `artifact/1` undefined. Needs Ahmad's spec.
- **SF-025 QAL claims.** 7 `True`-placeholder claims, informal quantum-biology as stated. Needs Ahmad's spec.
- **Cents-rounding bound open.** Floor to 1/100 with error < 1/100 is open proof debt in `coq/RoundingBounds.v`, not proved.
- **GitHub Pages not yet live.** https://ahmadaliparr.github.io/sovereign-finance/ returns 404 at time of writing. Activation is in progress.
- **`port/assertica` branch holds unique work.** 3 commits, 12 files / 4,796 lines not in `main`. Not merged, not deleted.
- **"Rolex" is undefined.** The quantum-circuit directive references "tearing out Rolex"; no definition was given.

## 17. Limitations

- **PF 470 + ParrFolioAlgebra 500 + QC 5,000 + RH 50 + README 500 are open debt by design.** Not closable under current axioms/spec. Do not claim them closed.
- **SF-015–SF-019 continuous cases.** Discrete/finite parts are kernel-checked; the continuous cases need Mathlib MeasureTheory/Probability, which is not in core Lean.
- **RH-DEBT 50.** 18 open conjectures are unsolved (RH, Lindelöf, zero-density, Li/Lagarias/Robin/Nyman-Beurling/Franel-Landau/de Bruijn-Newman/Weil criteria). 32 need analytic number theory infrastructure absent from core Lean.
- **The 3 `sorry` terms in Reimann-Operator** (`lean/RiemannDiracOperator.lean:99,151`, `research/red-functor/apd-64/failure-modes/GradingSimpStall.lean:23`) are not closable as stated. 0 in this repo.
- **Swift does not compile on this host.** All Swift verification is source audit only.
- **The 800-million-line quantum-circuit directive is not produced.** Tranche 1 is 5,000 items. The per-file Lean stack limit is ~5,000 defs. Do not claim 800 million.

## 18. Design philosophy

- **Exact first.** Money is rational. No floats in the finance core. A result counts only when the build, test or pipeline actually ran, with raw output, receipts, hashes or green CI to show for it.
- **Conservation, not approximation.** Every transfer, settlement, journal and sub-ledger preserves its total. Stochastic approximation is never the foundation.
- **Proof debt is a ledger, not prose.** Every obligation is a record with an id, a status and a file. Open debt is data. An obligation closes only by a kernel-checked proof with zero `sorry`/`Admitted` and no unverified axioms in `#print axioms` — never by author attestation.
- **Core only, by choice.** The Lean track is core Lean, no Mathlib import. That is deliberate foundation-building, not duplication.
- **Read the code first.** A README is a resume, never the source of truth. Every claim in this document traces to a file in the tree.
- **No AI contributions except what Ahmad approves.** This repo is a ledger for AI debt. No AI may contribute to it except Ahmad himself and what he explicitly approves.

## 19. Documentation index

| Document | What it is |
|---|---|
| `README.md` (this file) | Production resume. Numbered sections, every file labeled. |
| `audit/DEBT-LEDGER.md` | The proof-debt ledger in prose. |
| `audit/proof-debt.jsonl` | The ledger as data (6,050 entries). |
| `audit/lean-sorry-probe-2026-12-01.md` | Lean sorry probe (119 files, 3 real sorries, all in Reimann-Operator). |
| `audit/inventory.md` | Repository inventory. |
| `verify.sh` | Tranche-1 verification gate. |
| `Makefile` | Build targets. |
| `dylan-apple-workshop/chain-link-*.md` | Enforcement-chain contracts (Link 1 PASS, Link 2 PASS, Link 3 FAIL_GATE_3). |
| `k/sf-020-ngnk-transcript.txt` | SF-020 ngn/k execution transcript. |

## 20. License

GNU Affero General Public License, Version 3 (`LICENSE`).

All identities remain valid under the substitution of any ordered field for ℚ. The machine-checked developments instantiate the field with rationals and, where required by Lean's classical real numbers, with the reals.

File headers: AGPL-3.0-only (`SPDX-License-Identifier: AGPL-3.0-only`, `Copyright (C) 2026 AHMADALIPARR`) on every file that can take one. The Dylan files carry `SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001`.
