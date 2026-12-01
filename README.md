[![License: AGPL v3](https://img.shields.io/badge/License-AGPL%20v3-blue.svg)](https://www.gnu.org/licenses/agpl-3.0)
[![Lean](https://img.shields.io/badge/Lean-4-blue)](https://leanprover.github.io/)
[![Coq](https://img.shields.io/badge/Coq-8.18+-blue)](https://coq.inria.fr/)
[![Haskell](https://img.shields.io/badge/Haskell-GHC-blue)](https://www.haskell.org/)

# SOVEREIGN FINANCE

Exact arithmetic · Constructive mathematics · Financial computation · Algebraic modeling

## Mathematical disciplines

Sovereign Finance establishes financial computation through algebraic identities, rational representations, compositional accounting, discrete mathematical structures and machine-checkable propositions.

Monetary quantities, contractual relationships, settlement transformations, investment mathematics and portfolio relationships are represented through independent computational disciplines. Each discipline contributes a mathematical vocabulary for expressing financial behavior without requiring stochastic approximation as its foundational representation.

| Discipline | Mathematical carrier | Computational environment |
|---|---|---|
| Monetary algebra | Integers and rationals | Coq, Haskell, K |
| Accounting | Signed monetary quantities | Coq, Haskell, C# |
| Settlement | Balance transformations | Coq, Lean, Haskell |
| Capital accumulation | Rational exponentiation | Coq |
| Fixed-income valuation | Discounted payment sequences | Coq |
| Derivative mathematics | Payoff relationships | Coq |
| Portfolio mathematics | Covariance and weighted allocations | Coq, Lean |
| Logarithmic utility | Growth functions | Coq |
| Finite stochastic mathematics | Discrete mathematical carriers | Lean |
| Martingale mathematics | Conditional relationships | Lean |
| Convex mathematics | Convex combinations | Lean |
| Risk mathematics | Risk functionals | Lean |
| Partition arithmetic | Integer sequences | Coq, Haskell, OCaml, Scala, V |
| Entropy | Probability distributions and rational intervals | Coq, Haskell, OCaml, Scala, V |
| Constructive algebra | Dependent types and propositions | Lean |
| Financial serialization | Binary and structured records | K, C# |
| Computational logic | Relations and predicates | Prolog |
| Constraint mathematics | Satisfiability expressions | SMT-LIB |

## Monetary algebra

Monetary arithmetic begins with the representation of quantities over an explicitly defined numerical domain.

The rational numbers form a field supporting exact addition, subtraction, multiplication and division wherever the corresponding operation is defined.

$$
\mathbb{Q} = \{ a/b : a,b \in \mathbb{Z},\ b \neq 0 \}
$$

For monetary values represented by rational pairs:

$$
x = \frac{a}{b},\qquad y = \frac{c}{d}
$$

**Addition**

$$
x + y = \frac{ad + bc}{bd}
$$

**Subtraction**

$$
x - y = \frac{ad - bc}{bd}
$$

**Multiplication**

$$
xy = \frac{ac}{bd}
$$

**Division**

$$
\frac{x}{y} = \frac{ad}{bc}
$$

**Equality** (cross-multiplication)

$$
\frac{a}{b} = \frac{c}{d} \iff ad = bc
$$

The rational representation separates mathematical value from its decimal presentation. Monetary quantities retain their algebraic relationships throughout a sequence of calculations before conversion into a currency-specific presentation.

**Normalization** (GCD)

$$
\frac{a}{b} \mapsto \frac{a / \gcd(|a|,|b|)}{b / \gcd(|a|,|b|)}
$$

with sign convention on the denominator. Cancellation is an equivalence of fractions. The field axioms hold by construction of the carrier.

![Rational operations](rational-operations.svg)

| Property | Algebraic statement | Carrier |
|---|---|---|
| Closure under + | $x,y \in \mathbb{Q} \implies x+y \in \mathbb{Q}$ | $\mathbb{Q}$ |
| Closure under × | $x,y \in \mathbb{Q} \implies xy \in \mathbb{Q}$ | $\mathbb{Q}$ |
| Additive inverse | $x + (-x) = 0$ | $\mathbb{Q}$ |
| Multiplicative inverse | $x \neq 0 \implies x \cdot (1/x) = 1$ | $\mathbb{Q}$ |
| Distributivity | $x(y+z) = xy + xz$ | $\mathbb{Q}$ |
| Cross-multiplication equality | $ad = bc \iff a/b = c/d$ | $\mathbb{Z}$ |

### Monetary implementation paths

| Mathematical representation | Location |
|---|---|
| Rational currency computation | `haskell/Currency.hs` |
| Monetary conservation | `coq/LedgerConservation.v` |
| Monetary transfer | `lean/Transfer.lean` |
| Array-oriented arithmetic | `k/money.k` |
| Binary representation | `k/binary.k` |
| Monetary rounding | `coq/RoundingBounds.v` |

## Accounting mathematics

Accounting represents changes in monetary ownership through signed quantities.

Consider a financial state containing account balances:

$$
B = (b_1, b_2, \ldots, b_n)
$$

Its aggregate monetary quantity is:

$$
V(B) = \sum_{i=1}^{n} b_i
$$

A transfer of quantity $x$ between two accounts produces:

$$
b'_i = b_i - x,\qquad b'_j = b_j + x
$$

The corresponding aggregate relationship is:

$$
V(B') = V(B)
$$

![Double-entry conservation](double-entry.svg)

### Journal composition

Given balanced journal sequences $J_1$ and $J_2$:

$$
\sum J_1 = 0,\qquad \sum J_2 = 0
$$

Their concatenation preserves balance:

$$
\sum (J_1 \mathbin{+\!\!+} J_2) = 0
$$

## Capital accumulation

$$
A_n = P (1+r)^n
$$

![Compound growth](compound-growth.svg)

Formalization: `coq/CompoundInterest.v`.

## Discounted valuation

$$
PV = \sum_{t=0}^{T} C_t d^t,\qquad d = \frac{1}{1+r}
$$

Formalization: `coq/NetPresentValue.v`.

## Fixed-income mathematics

$$
B = \sum_{t=1}^{n} \frac{C}{(1+y)^t} + \frac{F}{(1+y)^n}
$$

Formalization: `coq/BondPricing.v`.

## Derivative payoff mathematics

$$
C_T - P_T = S_T - K
$$

Formalization: `coq/PutCallParity.v`, `coq/NoArbitrage.v`.

## Portfolio geometry

$$
V(w) = w^\top \Sigma w
$$

![Portfolio variance](portfolio-variance.svg)

Formalization: `coq/PortfolioVariance.v`.

## Logarithmic growth mathematics

$$
f^* = \frac{b p - q}{b}
$$

Formalization: `coq/KellyCriterion.v`.

## Partition mathematics

$$
\sum_{n=0}^{\infty} p(n) q^n = \prod_{k=1}^{\infty} (1 - q^k)^{-1}
$$

## Entropy mathematics

$$
H(P) = -\sum_{i=1}^{n} p_i \log_2 p_i
$$

![Entropy](entropy.svg)

## Front end

The front end is a Muse link (the workshop), not HTML on GitHub. No HTML goes on GitHub — C can, HTML never does, unless Pages is used.

The front end is the Heartbeat Octree Voxel Recall Renderer: a Three.js page that renders the voxel recall live. Beats stream in from the local SSE streamer; the seeded memory anchors light at load. The renderer shows Step, Amp, and Trit in the HUD, with a recall log of each beat.

The code that feeds it lives in `voxel/` on GitHub:

| File | What it is |
|---|---|
| `voxel/hb_octree_recall.c` | C11 heartbeat voxel recall — synthesizes voxels on a 32×32×32 grid, prints `RECALL` lines (step, amp, voxel, trit, key). Compiles with `gcc -O3 -std=c11`, runs exit 0, 6 RECALL lines. |
| `voxel/hb_sse_streamer.c` | Zero-dependency C11 POSIX HTTP/1.1 SSE streamer. Binds `127.0.0.1:8088`, serves `/events` as `text/event-stream`, broadcasts each JSONL beat from `hb_octree_recall`. Compiles with `gcc -O3 -std=c11 -pthread`. |
| `voxel/octree-diagram.jpg` | Octree diagram. |
| `voxel/ecg-waveform.jpg` | ECG waveform. |

Run order:

```
gcc -O3 -std=c11 voxel/hb_octree_recall.c -o hb_octree_recall
./hb_sse_streamer 8088 ./hb_octree_recall
```

Then open the Muse workshop link. The Dylan Apple Workshop code lives in `dylan-apple-workshop/` on GitHub (16 files): the Dylan frame (`AppleRecreationView.swift`, `DylanClient.swift`, `DylanFrame.swift`, `AgentUIState.swift`, `DylanOpHeld.swift`), the parser and extractor (`PatternExtractor.swift`, `CSSParser.swift`, `HTMLParser.swift`), the UOR Prism snapshot (`UORPrismSnapshot.swift`, `uor-prism-bg.css`), DOM tweaking (`DomTweaker.js`, `mod_dom_tweak.c`, `dom-tweak.conf`), and the enforcement-chain contracts (`chain-link-1-frame-contract.md`, `chain-link-2-mainactor-spring-hud.md`, `chain-link-3-metal-mtkview-120fps.md`).

`DylanFrame.swift` is pruned to 4 opcodes (0x01 hello, 0x0A updateAvatarPos, 0x0F congestion, 0x11 retireAgent). The 5 removed opcodes (0x0B setTitle, 0x0C setAgentCount, 0x0D drawWindowFrame, 0x0E synthesizeGlass, 0x10 spawnAgent) are held in `DylanOpHeld.swift`, out of the frame buffer. `AgentUIState.swift` is the @MainActor HUD state; `apply(frame)` handles all 4 opcodes. Enforcement chain: Link 1 PASS, Link 2 PASS, Link 3 FAIL_GATE_3 — `AvatarRenderer.draw()` never reads `state.avatarTarget`, never writes the 65,536-particle buffer, and never dispatches a compute or render pass, and there is no congestion frame-step shedding; Link 4 did not run.

## Complete real file-path tree

All paths below are present in the repository tree (310 total). Listing is by directory.

### Root

- `LICENSE`
- `Makefile`
- `README.md`
- `verify.sh`
- `lean-toolchain`
- `compound-growth.svg`
- `double-entry.svg`
- `entropy.svg`
- `portfolio-variance.svg`
- `rational-operations.svg`

### `.github/workflows/`

- `.github/workflows/devflow-finance-twin-csharp.yml`
- `.github/workflows/quantabeta-core-port.yml`

### `assertica/`

- `assertica/CONTRIBUTING.md`
- `assertica/LICENSE`
- `assertica/SECURITY.md`
- `assertica/assertica.cabal`
- `assertica/src/Assertica/Backend/CodeGen.hs`
- `assertica/src/Assertica/Backend/Emit.hs`
- `assertica/src/Assertica/Backend/ProofCompiler.hs`
- `assertica/src/Assertica/Backend/TermCompiler.hs`

### `audit/`

- `audit/DEBT-LEDGER.md`
- `audit/HKDSL-MATHLIB-REPORT.md`
- `audit/MythosDebtRecovery.lean`
- `audit/ProofDebtAudit.lean`
- `audit/assumptions.jsonl`
- `audit/inventory.md`
- `audit/lean-line-audit-2026-11-30.md`
- `audit/lean-sorry-probe-2026-12-01.md`
- `audit/lean-vs-mathlib-2026-11-30.md`
- `audit/license-check.md`
- `audit/proof-debt.jsonl`
- `audit/theorem-registry.jsonl`
- `audit/receipts/pf-lemmas.json`
- `audit/receipts/qsum_app.json`
- `audit/receipts/sf-004.json`
- `audit/receipts/sf-006.json`
- `audit/receipts/sf-009.json`
- `audit/receipts/sf-010.json`
- `audit/receipts/sf-011.json`
- `audit/receipts/sf-012.json`
- `audit/receipts/sf-013.json`
- `audit/receipts/sf-014.json`
- `audit/receipts/sf-023.json`
- `audit/receipts/sf-024.json`
- `audit/receipts/sf-025-parrpapers-mathlib.json`
- `audit/receipts/sf-025-qal-mathlib.json`
- `audit/receipts/sf-025.json`
- `audit/receipts/sf-026-prolog-seal.json`
- `audit/receipts/sf-026-refutations.json`
- `audit/receipts/sf-026-snapkitty-mathlib.json`
- `audit/receipts/sf-026.json`
- `audit/receipts/sf-parrfolio-algebra.json`
- `audit/receipts/sf-placeholder-carveout.json`

### `c/`

- `c/sf026_ops.c`

### `coq/`

- `coq/BondPricing.v`
- `coq/CompoundInterest.v`
- `coq/DoubleEntry.v`
- `coq/HolographicLedger.v`
- `coq/KellyCriterion.v`
- `coq/LedgerConservation.v`
- `coq/NetPresentValue.v`
- `coq/NoArbitrage.v`
- `coq/PortfolioVariance.v`
- `coq/PutCallParity.v`
- `coq/RoundingBounds.v`
- `coq/Settlement.v`

### `devflow-finance-twin-csharp/` (53 files)

Key paths include:
- `devflow-finance-twin-csharp/DevflowFinanceTwin.sln`
- `devflow-finance-twin-csharp/README.md`
- `devflow-finance-twin-csharp/.gitignore`
- `devflow-finance-twin-csharp/.github/workflows/dotnet.yml`
- `devflow-finance-twin-csharp/bench/DevflowFinanceTwin.Bench/Program.cs`
- `devflow-finance-twin-csharp/bench/DevflowFinanceTwin.Bench/DevflowFinanceTwin.Bench.csproj`

### `dylan-apple-workshop/` (16 files)

- `dylan-apple-workshop/AppleRecreationView.swift`
- `dylan-apple-workshop/DylanClient.swift`
- `dylan-apple-workshop/DylanFrame.swift`
- `dylan-apple-workshop/AgentUIState.swift`
- `dylan-apple-workshop/DylanOpHeld.swift`
- `dylan-apple-workshop/PatternExtractor.swift`
- `dylan-apple-workshop/CSSParser.swift`
- `dylan-apple-workshop/HTMLParser.swift`
- `dylan-apple-workshop/UORPrismSnapshot.swift`
- `dylan-apple-workshop/uor-prism-bg.css`
- `dylan-apple-workshop/DomTweaker.js`
- `dylan-apple-workshop/mod_dom_tweak.c`
- `dylan-apple-workshop/dom-tweak.conf`
- `dylan-apple-workshop/chain-link-1-frame-contract.md`
- `dylan-apple-workshop/chain-link-2-mainactor-spring-hud.md`
- `dylan-apple-workshop/chain-link-3-metal-mtkview-120fps.md`

### `haskell/`

- `haskell/Currency.hs`
- `haskell/Ledger.hs`
- `haskell/Settlement.hs`
- `haskell/Check.hs`
- `haskell/HoloLedger.hs`
- `haskell/SFOperators.hs`
- `haskell/Contracts.hs`
- `haskell/CheckContracts.hs`

### `hkdsl/` (19 files)

- `hkdsl/ParrFolio.lean`
- `hkdsl/ParrFolioAlgebra.lean`
- `hkdsl/ParrFolioAlgebra.v`
- `hkdsl/ParrFolioModel.lean`
- `hkdsl/ParrFolioAlgebraModel.lean`
- `hkdsl/ParrFolioPFInstance.lean`
- `hkdsl/ParrFolioTypeclass.lean`
- plus related QAL, SnapKitty, Mythos, and debt files

### `k/`

- `k/binary.k`
- `k/money.k`
- `k/ledger.k`
- `k/holographic.k`
- `k/sf-020-ngnk-checks.k`
- `k/sf-020-ngnk-transcript.txt`

### `lean/`

- `lean/Transfer.lean`
- `lean/HKDSL.lean`
- `lean/SF024.lean`
- `lean/SF025.lean`
- `lean/SF026.lean`
- `lean/BlackScholes.lean`
- `lean/ItoCalculus.lean`
- `lean/Martingale.lean`
- `lean/ConvexPortfolio.lean`
- `lean/RiskMeasures.lean`

### `mythos-compiler/` (22 files)

- `mythos-compiler/pyproject.toml`
- `mythos-compiler/src/__init__.py`
- `mythos-compiler/src/admission.py`
- `mythos-compiler/src/checkpoint_store.py`
- `mythos-compiler/src/compiler.py`
- `mythos-compiler/src/dependency_graph.py`
- `mythos-compiler/src/kernel_verifier.py`
- `mythos-compiler/src/lean_codegen.py`
- `mythos-compiler/src/lean_parser.py`
- `mythos-compiler/src/numerical_engine.py`
- `mythos-compiler/src/recursive_lemmas.py`
- `mythos-compiler/src/semantic_compressor.py`
- `mythos-compiler/src/symbolic_engine.py`
- `mythos-compiler/tests/test_admission.py`
- `mythos-compiler/tests/test_numerical_engine.py`
- `mythos-compiler/tests/test_recursive_lemmas.py`
- `mythos-compiler/tests/test_semantic_compressor.py`
- `mythos-compiler/tests/test_symbolic_engine.py`
- `mythos-compiler/lean/corpus/AlgebraIdentities.lean`
- `mythos-compiler/lean/corpus/PolynomialFamilies.lean`
- `mythos-compiler/lean/corpus/RationalChecks.lean`
- `mythos-compiler/lean/synthesized/MythosSynthesized.lean`

### `prolog/`

- `prolog/snapkitty_proofs.pl`
- `prolog/checks.pl`

### `quantabeta-core-port/` (93 files)

Partition and entropy modules across Coq, Haskell, OCaml, Scala, and V, including:
- `quantabeta-core-port/coq/Partition.v`
- `quantabeta-core-port/coq/TrueEntropy.v`
- `quantabeta-core-port/coq/VerifiedEntropy.v`
- `quantabeta-core-port/haskell/src/RamanujanOps/Partition.hs`
- `quantabeta-core-port/haskell/src/TrueEntropy.hs`
- `quantabeta-core-port/ocaml/partition.ml`
- `quantabeta-core-port/scala/src/Partition.scala`
- `quantabeta-core-port/v/quantabeta/partition.v`

### `smt/`

- `smt/Solvency.smt2`
- `smt/Exposure.smt2`

### `treasury/`

- 3 files (treasury-related modules)

### `voxel/`

- `voxel/hb_octree_recall.c`
- `voxel/hb_sse_streamer.c`
- `voxel/octree-diagram.jpg`
- `voxel/ecg-waveform.jpg`

Total paths: 310. All paths listed above are real and present in the repository.

## License

GNU Affero General Public License, Version 3.

All identities remain valid under the substitution of any ordered field for $\mathbb{Q}$. The machine-checked developments instantiate the field with rationals and, where required by Lean’s classical real numbers, with the reals.
