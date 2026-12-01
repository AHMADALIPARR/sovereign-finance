[![License: AGPL v3](https://img.shields.io/badge/License-AGPL%20v3-blue.svg)](https://www.gnu.org/licenses/agpl-3.0)
[![Lean](https://img.shields.io/badge/Lean-4-blue)](https://leanprover.github.io/)
[![Coq](https://img.shields.io/badge/Coq-8.18+-blue)](https://coq.inria.fr/)
[![Haskell](https://img.shields.io/badge/Haskell-GHC-blue)](https://www.haskell.org/)

# SOVEREIGN FINANCE

Exact arithmetic · Constructive mathematics · Financial computation · Algebraic modeling

> **Sift scope, stated plainly.** This README was written from a clean clone of remote main `25833d7` (2026-12-01). The tree has **311 tracked files, 60,996 lines**. The current README on main is 476 lines / 1,582 words and is replaced here. Full-line reads in this run: the current README, `verify.sh`, `Makefile`, `audit/DEBT-LEDGER.md`, `audit/inventory.md`, `audit/proof-debt.jsonl` (SF and PF entries), `audit/theorem-registry.jsonl` (first 30 of 161 lines), `audit/assumptions.jsonl`, `quantabeta-core-port/README.md`, `devflow-finance-twin-csharp/README.md`, the headers of `hkdsl/ReadmeProofDebt.lean`, `hkdsl/QuantumCircuitDebt.lean`, `hkdsl/RiemannHypothesisDebt.lean`, `dylan-apple-workshop/DylanAlphaMining.swift`, `dylan-apple-workshop/DylanFrame.swift`, `mythos-compiler/pyproject.toml`, `assertica/assertica.cabal`, and `lean/Evolve.lean`. The Coq, Lean, HKDSL, Prolog, C, K, Haskell, and SMT files were read in full in the Reimann-Operator full sift on 2026-12-01, and their classifications are carried here and re-checked against the sovereign-finance copies' headers. The individual quantabeta (93 files), devflow C# (53 files), mythos-compiler (22 files), assertica (4 files), and remaining Dylan (16 files) files are classified from their own READMEs, directory listings, and sampled headers — not claimed as 311/311 full-line reads. Nothing in this README is claimed green unless a receipt or a named run says so. Where the tree contradicts itself, this README says so instead of smoothing it over.

## 1. Status at a glance

- **Remote main:** `25833d7` — "Add DylanAlphaMining.swift: financial alpha mining on the Dylan opcodes" (2026-12-01). Parent `8002c80` (surgical Dylan chain paragraph, README 474 → 476 lines).
- **Tree:** 311 tracked files, 60,996 lines. Root `README.md` on main: 476 lines, 1,582 words — below the 5,000-word minimum. This replacement is written to that minimum.
- **Proof debt (ledger):** **6,050 total / 6,027 open / 23 closed** — `audit/DEBT-LEDGER.md` and `audit/proof-debt.jsonl`. The 6,027 open are SF-015–SF-019, SF-025, SF-026, plus 470 Parr-Folio lemmas (PF-aaaaa–PF-aeeee), plus 500 README-debt obligations, plus 50 Riemann-hypothesis obligations, plus 5,000 quantum-circuit obligations. The 23 closed are the Coq finance core (SF-001–SF-014, except the Kelly R part), HKDSL, T7, the Mathlib repairs, SF-020, SF-021, and the attested Mythos formal items. See section 10.
- **Coq finance core:** 12 files, all closed under the global context except the Kelly R part, which depends on exactly 4 standard `Coq.Reals` axioms. See section 5.
- **Lean finance core:** 5 files compiled by `verify.sh` (`Transfer`, `HKDSL`, `SF024`, `SF025`, `SF026`), core Lean v4.19.0, exit 0, zero sorry. Five more Lean files (`BlackScholes`, `ItoCalculus`, `Martingale`, `ConvexPortfolio`, `RiskMeasures`) are kernel-checked in their finite/discrete form and OPEN in their continuous form — blocked on Mathlib MeasureTheory/Probability, which is not in core Lean. See section 6.
- **Verification as written:** `verify.sh` **FAILS its own zero-python gate** — 17 `.py` files are present (mythos-compiler). That is stated in Known issues (section 19), not hidden. `verify.sh` does not compile `hkdsl/` (no Mathlib in this tree) and does not compile the five open Lean files.
- **GitHub Pages:** **Not active.** No Pages link in the current README, and no live Pages URL was verified in this sift. Do not treat any Pages URL in this file as live until Pages is enabled and the URL is fetched. The front end is a Muse workshop link, not HTML on GitHub. See section 16.
- **License:** root `LICENSE` is AGPLv3. License variance exists in the tree and is listed in section 19: Dylan files use `LicenseRef-Sovereign-Leviathan-SL-AGPL3-001`, `assertica/assertica.cabal` declares `BSL-1.0`, mythos-compiler files carry no AGPL headers, quantabeta files carry `SL-AGPL3-001` headers.
- **What this repo is not:** it is a standalone snapshot. The authoritative finance ledger lives in Reimann-Operator at `research/red-functor/sovereign-finance/audit/`. This repo's `audit/` is a copy of that work as synced; the two trees are not identical and are not claimed to be.

## 2. Repository layout

Every path below is present in the tree at `25833d7`. Counts are from `git ls-files` (311 files). Provenance words mean: **(original)** — the file as dropped or written by Ahmad; **(port)** — a port of a named upstream source, kept as written where the port README says so; **(addition)** — a file added later in this repo's history, as recorded in its header or receipt. Where provenance is not stated in the file, this README says "provenance not stated in file" instead of guessing.

| Directory | Files | What it is |
|---|---|---|
| root | 11 | `LICENSE`, `Makefile`, `README.md`, `verify.sh`, `lean-toolchain`, 5 SVG figures |
| `.github/workflows/` | 2 | CI for devflow C# and quantabeta |
| `assertica/` | 8 | Haskell assertion language, backend only in tree |
| `audit/` | 33 | Debt ledger, registries, receipts, audit notes |
| `c/` | 1 | SF-026 operations harness |
| `coq/` | 12 | Exact finance proofs |
| `devflow-finance-twin-csharp/` | 53 | C# finance-twin port |
| `dylan-apple-workshop/` | 17 | Swift Dylan frame + alpha mining |
| `haskell/` | 8 | Rational mirror of the Coq/Lean core |
| `hkdsl/` | 19 | HKDSL, Mythos, QAL, ParrPapers, ParrFolio, proof-debt ledgers |
| `imports/devflow/` | 2 | Devflow import schemas |
| `k/` | 6 | ngn/k specification |
| `lean/` | 11 | Core Lean finance + Evolve + mythos-isolated |
| `mythos-compiler/` | 22 | Python SymPy/NumPy/Lean compiler (the `.py` files) |
| `pq/` | 2 | Post-quantum twin harness |
| `prolog/` | 3 | Prolog attestation + checks |
| `quantabeta-core-port/` | 93 | Partition/entropy ports in 5 languages |
| `smt/` | 2 | Z3 constraint checks |
| `treasury/` | 3 | ZK circuit + upstream Lean |
| `voxel/` | 4 | Heartbeat octree voxel recall (C + images) |

### 2.1 Root files

- `LICENSE` (original) — full canonical AGPLv3 text, 661 lines.
- `Makefile` (addition) — `verify`, `coq`, `lean`, `haskell`, `prolog`, `smt`, `clean`, `sf026-ops` targets. See section 18.
- `README.md` (addition) — the file this document replaces: 476 lines, 1,582 words, sha256 `b75a787d6498599babdb448bf6c7cd4fbf4fe3ccba0bc8bfc1d28a139bfdc1be`.
- `verify.sh` (addition) — tranche-1 verifier. See section 18.
- `lean-toolchain` (addition) — 1 line: `leanprover/lean4:v4.19.0`.
- `compound-growth.svg` (original) — compound-growth figure.
- `double-entry.svg` (original) — double-entry conservation figure.
- `entropy.svg` (original) — entropy figure.
- `portfolio-variance.svg` (original) — portfolio-variance figure.
- `rational-operations.svg` (original) — rational-operations figure.

### 2.2 Workflows

- `.github/workflows/devflow-finance-twin-csharp.yml` (addition) — builds and tests the C# twin.
- `.github/workflows/quantabeta-core-port.yml` (addition) — scoped to `quantabeta-core-port/`.

## 3. Math foundations

Sovereign Finance establishes financial computation through algebraic identities, rational representations, compositional accounting, discrete mathematical structures, and machine-checkable propositions. Monetary quantities, contractual relationships, settlement transformations, investment mathematics, and portfolio relationships are represented through independent computational disciplines. Each discipline contributes a mathematical vocabulary for expressing financial behavior without requiring stochastic approximation as its foundational representation.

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

### 3.1 Monetary algebra

Monetary arithmetic begins with the representation of quantities over an explicitly defined numerical domain. The rational numbers form a field supporting exact addition, subtraction, multiplication, and division wherever the corresponding operation is defined.

$$
\mathbb{Q} = \{ a/b : a,b \in \mathbb{Z},\ b \neq 0 \}
$$

For monetary values represented by rational pairs $x = a/b$, $y = c/d$: addition $x+y = (ad+bc)/bd$, subtraction $x-y = (ad-bc)/bd$, multiplication $xy = ac/bd$, division $x/y = ad/bc$, equality by cross-multiplication $ad = bc$. Normalization is by GCD with sign convention on the denominator. Cancellation is an equivalence of fractions. The field axioms hold by construction of the carrier. The rational representation separates mathematical value from its decimal presentation: monetary quantities retain their algebraic relationships throughout a sequence of calculations before conversion into a currency-specific presentation.

The recorded assumption (`audit/assumptions.jsonl`) is that money is exact $\mathbb{Q}$ (Coq `QArith`, Haskell `Rational`, K `(num;den)` pairs) and that **no floats appear in any value** in the tranche-1 files. That assumption is a scope statement, not a proof about the later additions: the Dylan and Mythos files do use `Float` fields as data (see sections 9 and 15), and the mythos-compiler uses Python floats through SymPy/NumPy. The KCL qualification is also recorded: KCL $\mathbb{Q}$ operations are exact only while intermediates fit host int64 and `qnorm` quotients are exact integers below $2^{53}$; Coq $\mathbb{Q}$ is the unbounded exact reference.

### 3.2 Accounting mathematics

Accounting represents changes in monetary ownership through signed quantities. For a financial state $B = (b_1, \dots, b_n)$ with aggregate $V(B) = \sum b_i$, a transfer of $x$ from $i$ to $j$ gives $b'_i = b_i - x$, $b'_j = b_j + x$, and $V(B') = V(B)$. The recorded convention is debit positive, credit negative; balanced means amounts sum to zero. Given balanced journal sequences $J_1, J_2$ with $\sum J_1 = 0$ and $\sum J_2 = 0$, their concatenation preserves balance: $\sum (J_1 +\!\!+ J_2) = 0$.

### 3.3 Capital accumulation, discounted valuation, fixed income, derivatives, portfolio, logarithmic growth

Capital accumulation: $A_n = P(1+r)^n$ — `coq/CompoundInterest.v`. Discounted valuation: $PV = \sum_{t=0}^{T} C_t d^t$, $d = 1/(1+r)$ — `coq/NetPresentValue.v`. Fixed income: $B = \sum_{t=1}^{n} C/(1+y)^t + F/(1+y)^n$ — `coq/BondPricing.v`. Derivative payoff: $C_T - P_T = S_T - K$ — `coq/PutCallParity.v`, `coq/NoArbitrage.v`. The bare identity in `NoArbitrage.v` is $C - P = S - K \cdot d$ given $C$ defined by it; the discounting model is not proved there — that is recorded in `audit/assumptions.jsonl`, and the proved discounted form is in `PutCallParity.v` with an explicit present-value operator. Portfolio geometry: $V(w) = w^\top \Sigma w$ — `coq/PortfolioVariance.v`. Logarithmic growth: $f^* = (bp - q)/b$ — `coq/KellyCriterion.v`.

### 3.4 Partition and entropy mathematics

Partition mathematics: $\sum_{n=0}^{\infty} p(n) q^n = \prod_{k=1}^{\infty} (1-q^k)^{-1}$. Entropy mathematics: $H(P) = -\sum p_i \log_2 p_i$. Both are carried in the quantabeta port (section 11) across Coq, Haskell, OCaml, Scala, and V, with exact integer/rational carriers and a bounded Mpfr model for the floating-point parts. The port README records that the source Prolog `partition_numbers/2` does not return the partition numbers for $N \ge 3$ (newest-first accumulator) and that the ports compute what the clauses compute — that behaviour is preserved, not repaired.

## 4. Architecture

The architecture is layered by verification strength, not by language. The strongest layer is the Coq finance core (section 5): kernel-checked, closed under the global context, with negative tests that show the stated bounds are tight and the obvious false strengthenings are false. The next layer is core Lean (section 6): kernel-checked, standard axioms only, with the continuous cases explicitly open. The next layer is the Haskell/K mirrors (sections 7–8): executable Rational mirrors of the same statements, checked by `runghc` and by Ahmad's own ngn/k run for SF-020. The next layer is the HKDSL integration (section 9): Lean and Coq files that settle field-value identities and cross-references, with the cryptanalytic bounds they gesture at explicitly not proved in Lean. The outer layers are ports (sections 11–12), a Python compiler (section 14), a Swift workshop (section 15), and a C voxel front end (section 16) — each with its own stated limits, none of which is allowed to rewrite the inner layers' claims.

Data flows one way for verification: a claim is settled only by a kernel check (`coqc` / `lean` exit 0 with `#print axioms` as recorded) or, for the four Mythos items named in section 10, by the author's attestation that he holds the proof. A restatement settles the restated proposition; the as-stated form stays open where it is a distinct named theorem. Contradicted entries are FALSE as stated, not open for interpretation. That rule is stated in `audit/DEBT-LEDGER.md` and is followed in this README: where a file proves `True` by `trivial` as a cross-reference, this README calls it a cross-reference, not a proof of the named content.

The holographic ledger (`coq/HolographicLedger.v`) is the conservation spine: any sub-ledger of balanced transactions sums to zero, settled + outstanding = opened, with the Reimann seed 13 opened / 6 settled / 7 outstanding, the HKDSL sub-ledger 17/17/0, SF-024 1/1/0, SF-025 42/12/30, and SF-026 76/69/7 (the DEBT-LEDGER.md "Still open" table says 68 of 76 settled for SF-026 in one place — that discrepancy is flagged in section 19, not resolved here).

## 5. Coq — exact finance, 12 files

Toolchain recorded in the receipts: Coq 8.18.0, OCaml 4.14.1, `coqc -Q coq SovereignFinance coq/<File>.v` from the clone root. Every file below is (original) unless its header says otherwise. "Closed under the global context" means `#print assumptions` returned no axioms for the named theorems.

- `coq/LedgerConservation.v` (original) — transfer over Z and Q, conservation + no-overdraft. 4 theorems: `transfer_conservation`, `transfer_no_overdraft`, `qtransfer_conservation`, `qtransfer_no_overdraft`. SF-001. Closed.
- `coq/DoubleEntry.v` (original) — `qsum`, balanced journals, `qsum_app`, `ledger_conservation`. 3 theorems/lemmas. SF-002. Closed. `qsum_app` was already entry 22 in `audit/theorem-registry.jsonl`; receipt `audit/receipts/qsum_app.json` records independent re-verification only, no duplicate entry.
- `coq/HolographicLedger.v` (original) — `debt_conservation`, `holographic_subledger`, Reimann seed 13/6/7, HKDSL sub-ledger 17/17/0, SF-024 1/1/0, SF-025 42/12/30, SF-026 76/69/7. 19 theorems/lemmas. SF-022. Closed. Ledger rule: settled iff the Lean proposition as written is kernel-checked with standard axioms only; Mythos entries settle field-value identities, NOT the cryptanalytic bounds.
- `coq/Settlement.v` (original) — `settle_step`, `settle_batch` (Z and Q), batch conservation. 6 theorems/lemmas, including the NEGATIVE `qsettle_batch_not_always_zero`: a nonzero batch does not conserve to zero. SF-003/SF-004. Closed.
- `coq/RoundingBounds.v` (original) — Q exactness (add/sub cancel, mul/div cancel, zero transfer error), cents-floor error in $[0, 1/100)$ for ALL $x$ including negative. 14 theorems/lemmas, including the NEGATIVE `cents_floor_bound_tight`: the 1/200 bound is FALSE, witnessed at $x = 1/150$ — the bound is tight. SF-005/SF-006. Closed.
- `coq/NoArbitrage.v` (original) — `fx_roundtrip`, `fx_no_profit`, bare put-call parity identity. 3 theorems. SF-007/SF-008. Closed. The bare identity is $C - P = S - K \cdot d$ given $C$ defined by it; the discounting model is not proved here.
- `coq/CompoundInterest.v` (original) — compound recurrence and closed form. 13 theorems/lemmas, including the NEGATIVE `compound_not_simple_interest`. SF-010. Closed.
- `coq/NetPresentValue.v` (original) — net present value, finite discounted sums. 10 theorems/lemmas (`npv_app`, `npv_scale`, `npv_qsum`), including the NEGATIVE `npv_not_undiscounted`. SF-011. Closed.
- `coq/BondPricing.v` (original) — coupon-bond pricing, zero-rate boundary. 8 theorems/lemmas, including the NEGATIVE `bond_price_zero_rate_needs_principal`: at rate 0 the price is not the coupon sum alone. SF-012. Closed.
- `coq/PutCallParity.v` (original) — discounted put-call parity via an explicit present-value operator `pv` with named model hypotheses. 8 theorems/lemmas, including the NEGATIVE `discounted_parity_not_undiscounted`. SF-009. Closed. First draft was algebraically wrong ($(S-K)\cdot d$ is not $S - K\cdot d$); the proved version is recorded in the receipt.
- `coq/PortfolioVariance.v` (original) — covariance expansion, portfolio variance. 38 theorems/lemmas, including the NEGATIVE `port_var_cross_terms_matter`: diagonal-only sum (1/2) is not the variance (1) for two identical unit-weight assets over states [0;1]. SF-013. Closed. One benign Ltac warning (bound-variable collision on a `change` in `qsum_dsum_swap`); compilation still exits 0.
- `coq/KellyCriterion.v` (original) — Kelly objective, concavity, optimum, boundaries. 19 theorems/lemmas. SF-014. **Q part (6 theorems) closed under the global context. R part (9 theorems) NOT closed** — each depends on exactly the 4 standard `Coq.Reals` axioms (`ClassicalDedekindReals.sig_not_dec`, `sig_forall_dec`, `FunctionalExtensionality.functional_extensionality_dep`, `Classical_Prop.classic`) and nothing else. No ad-hoc axioms anywhere. The NEGATIVE `kelly_fraction_outside_not_optimal` is included ($f^* = -1/2$ for $b=1, p=1/4, q=3/4$ is not $\ge 0$).

## 6. Lean — core finance + HKDSL, 11 files

Toolchain: core Lean v4.19.0 (`lean-toolchain`: `leanprover/lean4:v4.19.0`), no Mathlib in this tree. `verify.sh` compiles only the first five files below; the rest are verified separately as recorded in the ledger.

- `lean/Transfer.lean` (original) — transfer over Int, conservation + no-overdraft. 2 theorems. Closed, exit 0.
- `lean/HKDSL.lean` (original) — HK-DSL T1–T8, validity, NAND kernel, trust seal. 17 theorems + 1 helper (`Nat.prime_iff_bounded`). SF-023. Closed, exit 0, `#print axioms` standard only (`propext`, `Quot.sound`, `Classical.choice`, `Lean.ofReduceBool` from `native_decide`). Pasted 25-prime seal and T7-alt remainder were incorrect; the theorems state the true values (seal `2305567963945518424753102147331756070`, remainder 672). T6 cross-reference is a proved `True` cross-reference, not a proved contraction rate. T7 rational form excluded (no `Rat` in core Lean) — see SF-024.
- `lean/SF024.lean` (original) — T7 rational identity, cross-multiplied Nat form: $100000 \cdot 32 = 1024 \cdot 3125$, $3125 \cdot 32 = 100000$, $672 \cdot 32 = 21 \cdot 1024$. 3 theorems. SF-024. Closed, exit 0, no axioms at all. The direct `Rat` identity is in `hkdsl/T7Rat.lean` (`HKDSL.scaling_factor_rat`, `(100000 : ℚ) / 1024 = 97.65625` by `norm_num`, axioms `[propext, Classical.choice, Quot.sound]`, zero sorry).
- `lean/SF025.lean` (original) — QAL + ParrPapers provable fragments, core Lean. 11 theorems + 1 helper. SF-025, OPEN. Ledger 42/12/30. The C/Matrix/R items, 7 QAL True placeholders (carved out 2026-11-30), `parr_conjecture`, and 3 jacobian statements are NOT reproduced as proved. Pasted 18-prime and 12-prime seals were false; true values are in the theorems (`117288381359406970983270` and `7420738134810`).
- `lean/SF026.lean` (original) — Mythos + SnapKittyProofs + BooleE7GKN provable fragments + Prolog attestation, core Lean. 62 theorems + 1 helper. SF-026, OPEN. Ledger 76/69/7. The 33 Mythos theorems prove field-value identities only. `gate_entropy_zero` as stated is FALSE and excluded; `trace_symmetry` as stated is FALSE (counterexample in the receipt: $I_4 = 116$ vs $-209$); the trust scalar true total is **0.461967**, not 0.461965 (exact 1/p² sum over the 11 mythos primes is 0.00021622, not 0.000214). The `True := trivial` cross-references were carved out 2026-11-30.
- `lean/BlackScholes.lean` (addition, other-chat work) — one-period binomial model + Black-Scholes assumptions as a structure. 5 theorems, exit 0. SF-015, OPEN and BLOCKED: the continuous model (geometric Brownian motion, Black-Scholes PDE, closed-form price) needs Brownian motion, the continuous Ito integral, and real analysis — none of that infrastructure exists in core Lean v4.19.0.
- `lean/ItoCalculus.lean` (addition) — finite/discrete Ito calculus: `FinPartition`, `Martingale`, `stochInt` (discrete martingale transform), `quadVar`, discrete Ito isometry. 26 theorems, exit 0. SF-016, OPEN and BLOCKED: continuous Ito integral/formula and SDEs need Mathlib MeasureTheory/Probability.
- `lean/Martingale.lean` (addition) — finite probability on `Fin n`, exact integer pairs, filtrations, conditional expectation, discrete martingales. 43 theorems, exit 0. SF-017, OPEN and BLOCKED: continuous-time martingales, convergence, optional stopping need Mathlib. An earlier Mathlib closure of SF-017 was reverted whole by PR #30; the core-Lean finite version stands.
- `lean/ConvexPortfolio.lean` (addition) — finite/discrete convex portfolio results. 14 theorems, exit 0. SF-018, OPEN and BLOCKED: continuous/infinite-dimensional convex analysis needs Mathlib.
- `lean/RiskMeasures.lean` (addition) — `MonetaryRiskMeasure` (mono, cashAdd, posHomog, subadd), two coherent examples proved (`pointRisk`, `worstCaseRisk`). 26 theorems, exit 0. SF-019, OPEN and BLOCKED: continuous/real-valued theory (L∞, dual representation, expected shortfall) needs Mathlib.
- `lean/Evolve.lean` (original, supplied by Ahmad 2026-11-30) — `evolve` iterates a step function; theorem `L500`: an invariant preserved by one step is preserved by any number of steps. `#print axioms L500`.
- `lean/mythos-isolated/MythosCryptanalysis_HoleProof.lean` (addition) — "synthesized Lean 4 proof (all holes filled)". Classification: holes filled by DEFINITION, not cryptanalysis — `mobiusBridge` state `guess := [state]` (guess ignored), so nonempty/guess-invariant are trivial; `hawk256` proves $256/2 = 128$ and $38 < 64$ on asserted record fields; `aes7` bounds prove the record's own fields. **No SPDX license header on this file.** SF-026-MYTHOS-FORMAL (HAWK / AES Möbius Bridge) is closed by author attestation only, not by kernel check — and the file the ledger cites for it, `lean/mythos-isolated/MythosCryptanalysis.lean`, is **NOT in this tree at `25833d7`** (`lean/mythos-isolated/` contains only `MythosCryptanalysis_HoleProof.lean`). That ledger-vs-tree gap is flagged here, not papered over.

## 7. Haskell — Rational mirror, 8 files

Toolchain: GHC (9.4.7 in the inventory; 9.6.6 in the canonical Contracts run). `haskell/Check.hs` is run by `verify.sh` via `runghc`.

- `haskell/Currency.hs` (original) — `Money = Rational`, transfer. 19 checks PASS.
- `haskell/Ledger.hs` (original) — `Entry`, `Transaction`, balanced, `ledgerTotal`. 19 checks PASS.
- `haskell/Settlement.hs` (original) — `settleStep`, `settleBatch`. 19 checks PASS.
- `haskell/Check.hs` (original) — 19 original checks + SF-023–SF-026 checks (T7, seals, QRA, FTS56, Mythos, SnapKitty). PASS.
- `haskell/HoloLedger.hs` (original) — `Obligation`, `obligationTx`, `subledgerTotal`, `holographic`, debt counts, Reimann seed 13. 19 checks PASS.
- `haskell/SFOperators.hs` (original) — HK-DSL operators: six prime seals, QRA route, FTS56 I4, Grover, five-pass, worm, receipts. PASS.
- `haskell/Contracts.hs` (addition, synced 2026-12-01) — contracts. SF-021, closed: canonical `Contracts.hs` synced from Reimann-Operator (306 lines, sha256 `76572910…`), fresh `runghc CheckContracts.hs` (GHC 9.4.7) exit 0, 37 checks PASS, 0 FAIL. Canonical run was GHC 9.6.6, 37 checks (PR #37).
- `haskell/CheckContracts.hs` (addition, synced 2026-12-01) — 37-check runner for `Contracts.hs`. See above.

## 8. K — ngn/k specification, 6 files

No ngn/k binary on this host; the K files are specification, not executed here. The same statements are executed in Coq, Haskell, and Z3. That is recorded in `audit/assumptions.jsonl`.

- `k/binary.k` (original, dropped file, unheaded) — Layer 0: canonical big-endian binary contract (KSB+), byte-identical as dropped, sha256 `fcdac80a…ee0`. 370 lines.
- `k/money.k` (original) — exact Q as `(num;den)`: gcd norm, `qmk`/`qadd`/`qsub`/`qneg`/`qmul`/`qeq`/`qle`/`qsum`. 34 lines. Spec, not executed.
- `k/ledger.k` (original) — `transfer`, `esum`, `balanced`, `post`, settle fold. 18 lines. Spec, not executed.
- `k/holographic.k` (original) — `subtotal`, `holo`, `qflag`, opened/settled/outstanding, `debtcheck`, Reimann seed 13. 38 lines. Spec, not executed.
- `k/sf-020-ngnk-checks.k` (addition, synced 2026-12-01) — SF-020 checks. sha256 `dc3731e0…`.
- `k/sf-020-ngnk-transcript.txt` (addition, synced 2026-12-01) — transcript of Ahmad's own ngn/k run (`/workspace/bin/k`, 2026-11-30 16:33:35 PST): 38 named checks PASS, "SF-020: PASS", exit 0. SF-020 is closed on that recorded run; no fresh re-run was possible on this host. The canonical k sources were synced from Reimann-Operator with dialect/syntax fixes only (lone `/` block-comment, gcd mod, `$[c;t;...]` else, `<=` comparison, Reimann seed, `qsum` composition, cycle-take); semantics unchanged.

## 9. HKDSL — 19 files

`hkdsl/` is the HKDSL integration layer: Lean (core and Mathlib), one Coq file, and one Prolog copy. The Mathlib files compile against Mathlib v4.34.0-rc1 from the Reimann-Operator Mathlib cache; `verify.sh` does not compile `hkdsl/` (this tree has no Mathlib).

- `hkdsl/BooleE7GKN.lean` (original) — Bool instances only (general BooleanAlgebra open); De Morgan by hand; Int instances of I4; `gl1_scaling_int` for $t = \pm 1$ only. `trace_symmetry` NOT included: FALSE (counterexample in SF-026 receipt). `gl1_scaling` general form FALSE as stated (counterexample $t=2$). The Huntington general BooleanAlgebra form IS proved (`and_idempotent`, `or_idempotent`, `absorption_and`, `absorption_or`, `complement_unique`). Does NOT compile against Mathlib v4.34.0-rc1 (extensive API drift, per DEBT-LEDGER.md).
- `hkdsl/L500_L510_Proofs.lean` (addition) — L500/L510 proofs. Provenance not stated in file header beyond the L500 name; see `lean/Evolve.lean` for the L500 theorem.
- `hkdsl/Mythos.lean` (original) — Mythos state machine, HAWK/AES/LEA/Serpent/Pauli records, Swarm, grover speedup as Nat halving (LINEAR model, not Grover √N), DiscoveryTimeline, 55-prime list, MythosTrustSeal v36 (trust_scalar 0.461965 as Float). Compiles exit 0 vs Mathlib (2 `decide` → `native_decide` fixes). Theorems are kernel-checked field-value assertions; they do NOT prove the cryptanalytic bounds. See section 10 for the corrected scalar.
- `hkdsl/Mythos14R.lean` (original) — PD-M01..M06 are `native_decide` numeric inequalities only ($2^{30} < 2^{98}$, $14 < 24$, etc.); they do NOT prove the LEA/HAWK/AES/Serpent cryptanalytic bounds the names gesture at.
- `hkdsl/ParrFolio.lean` (original, source Ahmad's PF message 2026-11-30) — PF calculus. Header: message claims 500 lemmas; text contains **470 distinct statements** (Block B lists 65, not 100); the 30 missing Block B statements are NOT invented. STATUS: OPEN PROOF DEBT — 470 `ParrFabricationDebt_*` defs (aaaaa..aeeee), 399 axiom vocabulary declarations, **0 theorems, 0 sorry**. "An axiom here introduces the PF vocabulary only; it proves nothing." 6 name typos normalised. Compiles exit 0, core Lean v4.19.0.
- `hkdsl/ParrFolioAlgebra.lean` (original) — "the clean five-hundred": 500 `ParrFabricationDebt_*` defs (aaaaa..adeee), same 399-axiom vocabulary (axiom lines byte-identical to `ParrFolio.lean`, verified by diff), 0 theorems, 0 sorry. **Both files re-declare the identical 399 axioms in namespace `ParrFolio` — they cannot both be imported into one Lean environment without duplicate declarations.** Receipt conflict: `audit/receipts/sf-parrfolio-algebra.json` describes a 500-theorem trivial-model proof; the file on main (1,430 lines) contains 500 defs + 399 axioms + 0 theorems and does NOT match that receipt. Ledger: PENDING RECONCILIATION; recording them as closed would duplicate the 470. Do NOT document the 500 as proved theorems.
- `hkdsl/ParrFolioAlgebra.v` (original) — Coq. Classification: built entirely on ~5 Parameter carrier types, ~60 Parameter predicates (including `UnlinkedAxiom`, a defect PREDICATE, not an axiom declaration), Inductive `GroundedClosure`, and ~45 unproved Hypothesis structural rules; its 11 lemmas are proved FROM those hypotheses. "Zero Admitted" is literally true (no `Admitted` keyword) but the file is axiomatic — must NOT be documented as theorems proved from first principles; the Hypothesis basis must be stated.
- `hkdsl/ParrFolioAlgebraModel.lean` (addition) — trivial-model file for the ParrFolioAlgebra receipt (carriers are Props; `Debt` is True, `EmptyDebt` is False, etc.). See the receipt conflict above.
- `hkdsl/ParrFolioModel.lean` (addition) — model file for ParrFolio. Provenance: model, not proof.
- `hkdsl/ParrFolioPFInstance.lean` (addition) — PF instance file.
- `hkdsl/ParrFolioTypeclass.lean` (addition) — PF typeclass file.
- `hkdsl/ParrPapers.lean` (original) — Mathlib v4.34.0-rc1, 14 theorems compile exit 0 (repaired 2026-11-30). `parr_conjecture` is a theorem proving the same statement — "vacuous as written" (does NOT prove the Jacobian Conjecture). `golden_convex_unique` restated with $0 \le a$ (original FALSE); `jordan_trace_preserving` restated with U unitary. 12-prime seal corrected to `7420738134810`.
- `hkdsl/QAL.lean` (original) — Quantum Artificial Life (Alvarez-Rodriguez et al. 2018, IBM ibmqx4). Mathlib, 15 theorems compile exit 0. **FLAG: `QubitState`/`IndividualState` use the Pi (SUP) norm on `Fin n → ℂ`, not L2 — the file's own comment says so; `encode_individual` is a sup-norm-1 construction, NOT an L2 unit-vector tensor product.** `mutation_unitary` PROVED; `replication_fidelity_bound` is trivial arithmetic; `ising_unitary` PROVED; `povm_complete` PROVED. §8 doc comment still states the FALSE seal `25,765,234,841,907,911,238,790` while the theorem states the corrected value `117288381359406970983270` — comment not updated. 7 True placeholders carved out 2026-11-30.
- `hkdsl/QuantumCircuitDebt.lean` (addition) — 5,000 quantum-circuit obligations, recursive, all open. See section 10.
- `hkdsl/ReadmeProofDebt.lean` (addition) — 500 README-debt obligations, all open. See section 10.
- `hkdsl/RiemannHypothesisDebt.lean` (addition) — 50 RH obligations, all open. See section 10.
- `hkdsl/SnapKittyProofs.lean` (original) — Mathlib, 11 theorems compile exit 0 (repaired 2026-11-30). `gate_entropy_zero` excluded as FALSE; 32-prime seal corrected to the true value. `gate_entropy_zero_cross_ref` carved out.
- `hkdsl/T7Rat.lean` (original) — direct Rat identity, see section 6.
- `hkdsl/snapkitty_proofs.pl` (original, Prolog copy) — **DIVERGENCE: this copy has `prime_seal_32 = 2195823589215267512839366265062130` (FALSE). The `prolog/snapkitty_proofs.pl` copy has the corrected true product `525896479052627740771371797072411912900610967452630`. Both copies contain the same 2 broken rules (`thermal_window_ordered` calls undefined `thermal_window/2`; `five_pass` calls undefined `artifact/1`).** Do not cite the hkdsl copy's seal value.

## 10. Audit and proof debt — 6,050 obligations

`audit/` is the ledger. Source of truth for statuses: `audit/proof-debt.jsonl`. Toolchain for every Coq verification: Coq 8.18.0, OCaml 4.14.1. Hashes are `sha256sum`.

### 10.1 Count

- **6,050 total / 6,027 open / 23 closed** (`audit/DEBT-LEDGER.md`).
- Closed by Workstream B (2026-11-29): 8 (SF-004, SF-006, SF-009–SF-014).
- Closed by SF-024: 1. Closed by attestation: 1 (SF-026-MYTHOS-FORMAL). Closed by Mathlib repairs: 3 (SF-025-QAL-MATHLIB, SF-025-PARRPAPERS-MATHLIB, SF-026-SNAPKITTY-MATHLIB). Closed by SF-021 sync: 1. Closed by SF-020 sync: 1.
- Added 2026-12-01: 500 README-debt obligations (README-DEBT-001–500), all open, in `hkdsl/ReadmeProofDebt.lean`; 50 RH obligations (RH-DEBT-001–050), all open, in `hkdsl/RiemannHypothesisDebt.lean`; 5,000 quantum-circuit obligations (QC-DEBT-000001–005000), all open, in `hkdsl/QuantumCircuitDebt.lean`.
- Open now: SF-015–SF-019, SF-025, SF-026, plus 470 Parr-Folio lemmas, plus the 500 + 50 + 5,000 above.
- The ledger rule (kernel check OR author attestation, per Ahmad 2026-11-30 — supersedes the earlier kernel-check-only rule): an entry is settled iff the Lean proposition as written is kernel-checked, OR the author (Ahmad Ali Parr) attests he holds the proof. A Mythos entry settles a proved field-value identity; it does NOT close the cryptanalytic bound the field gestures at — unless the author attests he holds the proof for that bound. A restatement settles the restated proposition; the as-stated form stays open. Contradicted entries are FALSE as stated.

### 10.2 The SF entries

- SF-001–SF-014: closed (Coq), except SF-014 R part on 4 standard axioms. See section 5.
- SF-015–SF-019: open, continuous forms blocked on Mathlib. See section 6.
- SF-020: closed (Ahmad's ngn/k run, 38 checks). SF-021: closed (Haskell contracts, 37 checks). SF-022: closed (holographic ledger). SF-023: closed (HKDSL). SF-024: closed (T7).
- SF-025: open (42/12/30). The remaining genuinely-open items are the 7 QAL True-placeholder claims (carved out; informal quantum-biology statements, NOT formalizable as stated without a specification from Ahmad) plus the C/Matrix/R items, jacobian statements, and as-stated R forms.
- SF-026: open (76/69/7). The 7 outstanding in the Coq ledger are now resolved except 2, by kernel-checked Lean theorems (receipt `sf-026-refutations.json`): REFUTED — `gate_entropy_zero`, `trace_symmetry`, `mythos_trust_scalar` (true total 0.461967), `gl1_scaling` (general form); PROVED — the Huntington general BooleanAlgebra form (5 theorems). The remaining genuinely-open SF-026 items are 2: Prolog `thermal_window_ordered` and `five_pass` (undefined predicates, repair-ambiguous, BLOCKED without a specification from Ahmad).
- SF-026-MYTHOS-FORMAL: closed by author attestation (HAWK lattice automorphism, AES Möbius Bridge). The Lean file still contains sorry and states `True`; the proof is held by the author, not in the file.
- SF-025-QAL-MATHLIB, SF-025-PARRPAPERS-MATHLIB, SF-026-SNAPKITTY-MATHLIB: closed by Mathlib repairs (15 / 14 / 11 theorems).

### 10.3 The large open blocks

- **Parr-Folio (470, PF-aaaaa–PF-aeeee):** all open. Every one is an implication between undefined predicates; closing one would require an axiom (banned) or a circular definition. They stay open until Ahmad supplies predicate definitions or the 30 missing Block B statements. Receipt `audit/receipts/pf-lemmas.json`.
- **README-debt (500, README-DEBT-001–500):** all open, in `hkdsl/ReadmeProofDebt.lean` (583 lines, zero axiom, zero sorry). Categories: placeholder text, unverified command, missing scope boundary, ungrounded architecture claim, missing failure mode, missing environment spec, missing license/status. This README is itself the attempt to discharge the README-debt class — it does not close the 500 entries by being written; each entry closes only when genuine kernel-checked proof work (or the recorded verification it names) discharges it.
- **RH-debt (50, RH-DEBT-001–050):** all open, in `hkdsl/RiemannHypothesisDebt.lean` (118 lines). Topics: analytic continuation, functional equation, zero strip bounds, explicit formula, prime counting, Lindelöf/convexity, Euler product, equivalent criteria. Nothing here proves RH.
- **Quantum-circuit debt (5,000, QC-DEBT-000001–005000):** all open, in `hkdsl/QuantumCircuitDebt.lean` (5,056 lines, zero axiom/sorry). Recursive: a circuit is a gate, or a sequence/parallel composition of two subcircuits; debt recurses into subcircuits. Nothing proves any unitary, equivalence, measurement outcome, or error-correction bound.

### 10.4 Audit files

- `audit/DEBT-LEDGER.md` (addition) — the count and the closed/open tables above. Note: its "Still open" table says SF-026 is "68 of 76 settled" while `proof-debt.jsonl` says 76/69/7 — flagged in section 19.
- `audit/HKDSL-MATHLIB-REPORT.md` (addition) — Mathlib v4.34.0-rc1 verification report for `hkdsl/`. QAL and ParrPapers now compile exit 0 after repair; `hkdsl/BooleE7GKN.lean` still does not compile.
- `audit/MythosDebtRecovery.lean` (addition) — AUDIT/RECOVERY file, not a proof file. Header: "Compiler unavailable locally… Lean proofs below are proposed, not compiler-certified." Findings: (1) `gate_entropy_zero_cross_ref` proves True, not the invariant; (2) `v36_complete` disjunction ≠ completeness; (3) **TRUST SCALAR CORRECTED: mythos contribution = 0.00021622201147420187… (exact ℚ fraction), combined = 0.46196722201147420187… (6dp 0.461967), NOT 0.461965; original contribution 214/1000000 FALSE; baseline 0.461751 remains a supplied input, NOT independently derived**; (4) Boolean instances do not discharge general BooleanAlgebra debt; (5) recorded empirical findings are not mathematical proofs; (6) `native_decide` declarations require axiom inspection; (7) cryptanalytic attack-development obligations remain excluded. Footer: original declaration inventory INCOMPLETE, pinned compiler verification BLOCKED, axiom inspection NOT AVAILABLE, "Zero remaining proof debt cannot yet be certified." `#print axioms` ×38.
- `audit/ProofDebtAudit.lean` (addition) — proof-debt audit file.
- `audit/assumptions.jsonl` (addition) — 6 recorded assumptions (exact Q, KCL int64/$2^{53}$ limit, no ngn/k binary, Z3 unsat is constraint check only, NoArbitrage bare identity, debit-positive/credit-negative).
- `audit/inventory.md` (addition) — **STALE. Do not cite as current.** Claims 61 files, 8,627 lines, README 171 lines, `proof-debt.jsonl` 26 lines, 17 closed/9 open, receipts 13 files. The tree is now 311 files with 6,050 obligations and 21 receipts.
- `audit/lean-line-audit-2026-11-30.md` (addition) — Lean line audit, 2026-11-30.
- `audit/lean-sorry-probe-2026-12-01.md` (addition) — Lean sorry probe, 2026-12-01. Real sorry terms: 3 across the two repos (2 in Reimann-Operator `lean/RiemannDiracOperator.lean`, 1 deliberate stall model); 0 real admits. Standalone sovereign-finance 33/33 Lean files closed (all word-hits were prose/comments).
- `audit/lean-vs-mathlib-2026-11-30.md` (addition) — Lean vs Mathlib comparison.
- `audit/license-check.md` (addition) — license check record.
- `audit/proof-debt.jsonl` (addition) — 6,050 entries (SF, PF, README-DEBT, RH-DEBT, QC-DEBT). Source of truth for statuses.
- `audit/theorem-registry.jsonl` (addition) — 161 lines, proved theorems with checker + result. (Inventory.md says 160 — off by one.)
- `audit/receipts/` (addition) — 21 JSON receipts, one per file: `pf-lemmas.json`, `qsum_app.json`, `sf-004.json`, `sf-006.json`, `sf-009.json`, `sf-010.json`, `sf-011.json`, `sf-012.json`, `sf-013.json`, `sf-014.json`, `sf-023.json`, `sf-024.json`, `sf-025-parrpapers-mathlib.json`, `sf-025-qal-mathlib.json`, `sf-025.json`, `sf-026-prolog-seal.json`, `sf-026-refutations.json`, `sf-026-snapkitty-mathlib.json`, `sf-026.json`, `sf-parrfolio-algebra.json`, `sf-placeholder-carveout.json`. The `sf-parrfolio-algebra.json` receipt conflicts with the file on main (see section 9) — ledger update held for Ahmad's call. The `sf-placeholder-carveout.json` receipt records 12 placeholders carved out across 5 files (QAL 7, BooleE7GKN 2, SnapKittyProofs 1, HKDSL T6 1, SF026 1); theorem counts after carveout: BooleE7GKN 14, QAL 15, SnapKittyProofs 11, HKDSL 17, SF026 62; all re-verified exit 0.

## 11. Quantabeta core port — 93 files

Port of `SNAPKITTYWEST/quantabeta-core` (Rust crates, `haskell/`, `lean/`, `logic/`) to Haskell, Scala, Coq, OCaml, and V. Port README: `quantabeta-core-port/README.md` (addition, SL-AGPL3-001 header). CI: `.github/workflows/quantabeta-core-port.yml`, scoped to this folder. Each source test is ported to every language: Haskell `test/Main.hs` (tasty), Scala `test/QuantaBetaSuite.test.scala` (munit), Coq `Tests.v` (Examples), OCaml `test_main.ml`, V `quantabeta/quantabeta_test.v`.

### 11.1 Port README and build files (port)

- `quantabeta-core-port/README.md` — port map, number model, behaviour-kept-as-written, not-ported list. See the summary at the top of this section; the full "Not ported, or changed" list is in that file, including the false-as-stated `deligne_hecke_bound` and `trivially_robust_increasing` (both negations proved in the Coq port).
- `quantabeta-core-port/coq/Makefile` (port) — `make` checks every proof and Example. Coq 8.20, stdlib only.
- `quantabeta-core-port/ocaml/Makefile` (port) — `make all && make test`. OCaml, compiler + bundled `unix`.
- `quantabeta-core-port/haskell/cabal.project` (port) — Cabal project.
- `quantabeta-core-port/haskell/quantabeta-core-port.cabal` (port) — GHC 9.6, Hackage: `array`, `bytestring`, `containers`, `cryptohash-sha256`, `time`. `cabal build all --enable-tests && cabal test all`.
- `quantabeta-core-port/scala/project.scala` (port) — Scala 3.3 (scala-cli), JDK only, `munit` for tests. `scala-cli test .`.
- `quantabeta-core-port/v/v.mod` (port) — V 0.5.2, vlib only. `v test quantabeta`.
- `quantabeta-core-port/v/main.v` (port) — V entry point.

### 11.2 Coq port — 18 files (port)

`quantabeta-core-port/coq/Backtest.v`, `quantabeta-core-port/coq/EntropyBridge.v`, `quantabeta-core-port/coq/FactorSynthesis.v`, `quantabeta-core-port/coq/Features.v`, `quantabeta-core-port/coq/Hecke.v`, `quantabeta-core-port/coq/InvariantSearch.v`, `quantabeta-core-port/coq/Main.v` (the two banner lines as a value; Coq has no executable `main`), `quantabeta-core-port/coq/Mpfr.v` (`log2` refinement loop bounded at 10 doublings, returns `None` if it never settles), `quantabeta-core-port/coq/Partition.v`, `quantabeta-core-port/coq/QBStr.v`, `quantabeta-core-port/coq/QSeries.v`, `quantabeta-core-port/coq/Sha256.v`, `quantabeta-core-port/coq/Tests.v` (Examples), `quantabeta-core-port/coq/TrueEntropy.v`, `quantabeta-core-port/coq/Validation.v` (the Lean Validation port: `Tick`/`pnl`/`IsRobust` over raw prices; `ramanujan_partition_congruence_5` proved for $k \le 50$ with real partition numbers; `deligne_hecke_bound_false` and `trivially_robust_increasing_false` prove the negations of the false-as-stated source claims), `quantabeta-core-port/coq/VerifiedEntropy.v`, `quantabeta-core-port/coq/Worm.v`. Plus `quantabeta-core-port/coq/Makefile` above.

### 11.3 Haskell port (port)

- `quantabeta-core-port/haskell/src/QuantaBeta/Core/Backtest.hs`, `quantabeta-core-port/haskell/src/QuantaBeta/Core/Features.hs`, `quantabeta-core-port/haskell/src/QuantaBeta/Core/RustFmt.hs`, `quantabeta-core-port/haskell/src/QuantaBeta/Core/Worm.hs` — core (backtest, features, Rust formatting, worm ledger).
- `quantabeta-core-port/haskell/src/RamanujanOps/Partition.hs`, `quantabeta-core-port/haskell/src/RamanujanOps/Hecke.hs`, `quantabeta-core-port/haskell/src/RamanujanOps/QSeries.hs` — partition congruences, Hecke operators, q-series.
- `quantabeta-core-port/haskell/src/TrueEntropy.hs`, `quantabeta-core-port/haskell/src/TrueEntropy/Mpfr.hs` — Shannon entropy point value, interval, symbolic form; Mpfr model.
- `quantabeta-core-port/haskell/src/Verified/Entropy.hs` — **does NOT compile** (`Data.List` does not export `toList`); kept byte-for-byte. The build uses `quantabeta-core-port/haskell/src/Verified/Entropy_checked.hs`, which imports `toList` from `Data.Foldable`.
- `quantabeta-core-port/haskell/src/Logic/EntropyBridge.hs`, `quantabeta-core-port/haskell/src/Logic/FactorSynthesis.hs` — entropy bridge, factor synthesis.
- `quantabeta-core-port/haskell/src/Quantabeta/InvariantSearch.hs`, `quantabeta-core-port/haskell/src/Quantabeta/Validation.hs` — invariant grammar/search/ranking, factor/tick/noise types.
- `quantabeta-core-port/haskell/app/Main.hs` (port) — application entry.
- `quantabeta-core-port/haskell/test/Main.hs` (port) — tasty tests.

### 11.4 OCaml port — 19 files (port)

`quantabeta-core-port/ocaml/backtest.ml`, `quantabeta-core-port/ocaml/bigint.ml`, `quantabeta-core-port/ocaml/entropy_bridge.ml`, `quantabeta-core-port/ocaml/factor_synthesis.ml`, `quantabeta-core-port/ocaml/features.ml`, `quantabeta-core-port/ocaml/hecke.ml`, `quantabeta-core-port/ocaml/invariant_search.ml`, `quantabeta-core-port/ocaml/main.ml`, `quantabeta-core-port/ocaml/mpfr.ml`, `quantabeta-core-port/ocaml/partition.ml`, `quantabeta-core-port/ocaml/qseries.ml`, `quantabeta-core-port/ocaml/rational.ml`, `quantabeta-core-port/ocaml/sha256.ml`, `quantabeta-core-port/ocaml/test_main.ml`, `quantabeta-core-port/ocaml/true_entropy.ml`, `quantabeta-core-port/ocaml/validation.ml`, `quantabeta-core-port/ocaml/verified_entropy.ml`, `quantabeta-core-port/ocaml/worm.ml`. Plus `quantabeta-core-port/ocaml/Makefile` above. OCaml and V use the in-tree `bigint`/`rational` modules; Coq uses `Z` and `Q`.

### 11.5 Scala port — 16 files (port)

`quantabeta-core-port/scala/src/Backtest.scala`, `quantabeta-core-port/scala/src/EntropyBridge.scala`, `quantabeta-core-port/scala/src/FactorSynthesis.scala`, `quantabeta-core-port/scala/src/Features.scala`, `quantabeta-core-port/scala/src/Hecke.scala`, `quantabeta-core-port/scala/src/InvariantSearch.scala`, `quantabeta-core-port/scala/src/Main.scala`, `quantabeta-core-port/scala/src/Mpfr.scala`, `quantabeta-core-port/scala/src/Partition.scala`, `quantabeta-core-port/scala/src/QSeries.scala`, `quantabeta-core-port/scala/src/Rational.scala`, `quantabeta-core-port/scala/src/RustFmt.scala`, `quantabeta-core-port/scala/src/TrueEntropy.scala`, `quantabeta-core-port/scala/src/Validation.scala`, `quantabeta-core-port/scala/src/VerifiedEntropy.scala`, `quantabeta-core-port/scala/src/Worm.scala`. Plus `quantabeta-core-port/scala/test/QuantaBetaSuite.test.scala` (munit).

### 11.6 V port — 15 files (port)

`quantabeta-core-port/v/quantabeta/backtest.v`, `quantabeta-core-port/v/quantabeta/entropy_bridge.v`, `quantabeta-core-port/v/quantabeta/factor_synthesis.v`, `quantabeta-core-port/v/quantabeta/features.v`, `quantabeta-core-port/v/quantabeta/hecke.v`, `quantabeta-core-port/v/quantabeta/invariant_search.v`, `quantabeta-core-port/v/quantabeta/mpfr.v`, `quantabeta-core-port/v/quantabeta/partition.v`, `quantabeta-core-port/v/quantabeta/qseries.v`, `quantabeta-core-port/v/quantabeta/quantabeta_test.v`, `quantabeta-core-port/v/quantabeta/rational.v`, `quantabeta-core-port/v/quantabeta/true_entropy.v`, `quantabeta-core-port/v/quantabeta/validation.v`, `quantabeta-core-port/v/quantabeta/verified_entropy.v`, `quantabeta-core-port/v/quantabeta/worm.v`. Plus `quantabeta-core-port/v/main.v` and `quantabeta-core-port/v/v.mod` above.

## 12. Devflow finance twin (C#) — 53 files

C# port of the finance-twin sources from `SNAPKITTYWEST/devflow-finance-twin`. .NET 8 class library, console CLI/sandbox, xUnit test project. Port README: `devflow-finance-twin-csharp/README.md` (addition). Build/test: `dotnet build -m:1`, `dotnet test -m:1` (requires .NET 8 SDK). The GitHub Actions workflow in this repo runs those two commands against this folder.

### 12.1 Library core (port)

- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/FinanceTwinEngine.cs` — `FinanceTwinEngine` / `Money` / `RateLimiter`: `CREATE_ACCOUNT`, `POST_TRANSACTION`, `CREATE_INVOICE`, `RECORD_PAYMENT`, `CREATE_OBLIGATION`, `APPROVE_TRANSACTION`, `REJECT_TRANSACTION`, `REVERSE_TRANSACTION`. Money quantized to 4 decimal places, `MidpointRounding.ToEven`. `MaxBalance` `99999999999999999.9999`; `MaxTransactionAmount` `99999999999999.9999`.
- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/WormStorageEngine.cs` — append-only JSONL SHA-256 prev-hash chain. Hash canonicalization uses compact sorted-key JSON; the written line uses default separators, matching the Python source.
- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/CryptographicAuditLayer.cs` — SHA-256 decision seals and chain verification.
- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/QuantumAbstractionLayer.cs` — SHA3-256 entropy, QAOA-style weight adjustment (`1 + (int(entropy[:4],16)/65535)*0.05`), random bytes, hashing.
- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/BankSandbox.cs` — treasury/customer sample posted through the engine.
- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/AccountRegistry.cs`, `devflow-finance-twin-csharp/src/DevflowFinanceTwin/LedgerReplay.cs`, `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Isa.cs`, `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Sha256Compress.cs` (`Sha256CompressWat` — the simplified single-round compression from `sha256.wat`, not a full SHA-256), `devflow-finance-twin-csharp/src/DevflowFinanceTwin/PyJson.cs`, `devflow-finance-twin-csharp/src/DevflowFinanceTwin/NandDag.cs`, `devflow-finance-twin-csharp/src/DevflowFinanceTwin/NandVm.cs` (`NandVm` from `he-binary-functor/nand-architecture/rust/src/lib.rs`; `NandDag` from `gfnand/src/nand_lowering.rs`).
- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Integration/NandAlu.cs`, `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Integration/SystemPipeline.cs` — `SystemPipeline` runs every command through the ported components in one pass (engine → WORM chain → seal check → i64 balances → NAND add/sub checked against the registry → COBOL post → RPGLE reversal → Scala SHA-256 chain → PL/I hash block → sovereign ledger event → WASM op-code checksum). `Verify()` re-checks every chain and the invariants in `lean/Transfer.lean`, `coq/LedgerConservation.v`, `coq/DoubleEntry.v`, `coq/Settlement.v`, and `k/holographic.k`.
- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Sovereign/Ledger/LedgerEngine.cs`, `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Sovereign/Ledger/Event.cs`, `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Sovereign/Ledger/Serialization.cs`, `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Sovereign/Ledger/Io.cs` — sovereign ledger (port of `sovereign/ledger/*.go`): hash-chained events, Merkle proofs, seal/verify/replay/export, JSON serialization, file/stream I/O. Event hashes use compact JSON of the canonical field set, matching `encoding/json.Marshal` field order. The Go `gob` format is NOT reproduced wire-for-wire; `FormatGob` still emits JSON and is only a C# round-trip.
- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Wasm/RuntimeWat.cs`, `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Wasm/WasmMemory.cs`, `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Wasm/WormFrameWat.cs` — WASM ports (`AccountRegistry`, `LedgerReplay` with XOR checksum seed `0x534F5652`, 32-byte stride; `RuntimeWat` exports including `validate_quantum_output`, `twin_simulate_execution`, `check_leverage`, `amm_swap`, `bifrost_handshake`, `firmware_flash_bios`, `engine_tick`, `initialize`; `WormFrameWat` with `compute_fast_merkle_root`, seed `0x534F56524549474E`, rotate-left 13 XOR fold).
- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Finance/Cobol/Ledgwycb.cs`, `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Finance/Cobol/LedgerPost.cs`, `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Finance/Cobol/WormBridge.cs`, `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Finance/Cobol/Achrtrn.cs` — COBOL ports (`Ledgwycb` 128-byte request/response, missing company → `BADREQ`, otherwise simulated success, ledger seq `000001234`; `LedgerPost` indexed post/add; `Achrtrn` ACH return eligibility, NACHA reason table).
- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Finance/Pli/TreasuryLedger.cs`, `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Finance/Pli/TreasuryRecords.cs` — PL/I treasury record layouts and pipeline, including the `HASH_BLOCK` placeholder (`ACC * 31 + 17` mod `2147483647`, concatenated HEX padded to 64 characters).
- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Finance/Rpgle/EodDriver.cs`, `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Finance/Rpgle/JsonExtractField.cs` (as written, a successful extract copies the field name, not the JSON value), `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Finance/Rpgle/LedgwyRpg.cs`, `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Finance/Rpgle/LedrevSrv.cs` (reversal eligibility, DR/CR flip, idempotent `ALREADYREV`).
- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Finance/Scala/BuildSettings.cs` (records `build.sbt` name, version, Scala 3.3.1, ZIO 2.1.1), `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Finance/Scala/TreasuryPipeline.cs`, `devflow-finance-twin-csharp/src/DevflowFinanceTwin/Finance/Scala/TreasuryZio.cs` (SHA-256 chain, 128-byte big-endian entries, 4096-byte payload; `WormStore.LastHash` always returns 64 zeros, as in the Scala source).
- `devflow-finance-twin-csharp/src/DevflowFinanceTwin/DevflowFinanceTwin.csproj` (port) — library project.
- `devflow-finance-twin-csharp/src/DevflowFinanceTwin.Cli/` (port) — CLI: `CREATE_ACCOUNT`, `POST_TRANSACTION`, `CREATE_INVOICE`, `VERIFY_HISTORY`, `STATUS`, `SANDBOX`, `PIPELINE`. `dotnet run --project src/DevflowFinanceTwin.Cli -- STATUS --storage ledger.worm`; `dotnet run --project src/DevflowFinanceTwin.Cli -- PIPELINE --dir pipeline-run`.
- `devflow-finance-twin-csharp/DevflowFinanceTwin.sln` (port), `devflow-finance-twin-csharp/global.json` (port) — solution and SDK pin.
- `devflow-finance-twin-csharp/README.md` (port) — the full component list, CLI, pipeline table, and benchmarks below.

### 12.2 Tests, bench, excluded (port)

- `devflow-finance-twin-csharp/tests/DevflowFinanceTwin.Tests/StackTests.cs`, `devflow-finance-twin-csharp/tests/DevflowFinanceTwin.Tests/FinanceAndWasmTests.cs`, `devflow-finance-twin-csharp/tests/DevflowFinanceTwin.Tests/SovereignLedgerTests.cs`, `devflow-finance-twin-csharp/tests/DevflowFinanceTwin.Tests/SystemPipelineTests.cs`, `devflow-finance-twin-csharp/tests/DevflowFinanceTwin.Tests/EdgeTests.cs`, `devflow-finance-twin-csharp/tests/DevflowFinanceTwin.Tests/DevflowFinanceTwin.Tests.csproj` — xUnit ports of `tests/test_stack.py` (91 cases) and `sovereign/ledger/ledger_test.go` / `example_test.go`, plus ACH/reversal/WAT/Scala/JSON-extract tests.
- `devflow-finance-twin-csharp/bench/DevflowFinanceTwin.Bench/Program.cs`, `devflow-finance-twin-csharp/bench/DevflowFinanceTwin.Bench/DevflowFinanceTwin.Bench.csproj` — BenchmarkDotNet 0.14.0. Benchmarks as reported in the port README (measured 2026-11-30, Intel Xeon 8 cores 2.4 GHz, Debian 13, .NET SDK 8.0.428, runtime .NET 8.0.34, X64 RyuJIT AVX-512; 1 launch, 3 warmup, 10 iterations; times per operation): `TwinPostTransaction` 1.259 ms, `PipelineTransfer` 1.376 ms, `WormAppend` 251.155 µs, `WormVerifyIntegrity` 3.514 µs/record, `AuditSealChainVerify` 4.639 µs/seal, `SovereignHashChainVerify` 2.054 µs/event, `LedgerReplayVerify` 0.5213 ns/event, `AccountRegistryPost` 53.5827 ns. NAND vs native: `NativeAdd` 0.5150 ns, `NandDagAdd` 2,343.2481 ns (ratio 4,549.89), `NandDagSub` 3,277.2769 ns (6,363.49), `NandVmAdd` 10,787.1567 ns (20,945.43). NOT re-measured in this sift; quoted from the port README.
- `devflow-finance-twin-csharp/excluded/finance-csharp/LedgerGateway.cs`, `devflow-finance-twin-csharp/excluded/finance-csharp/RtpRailAdapter.cs` — **excluded, NOT compiled, NOT in any `.csproj`**. Byte-for-byte copies of `finance/csharp/` in the source repo. `RtpRailAdapter.cs` references types that do not exist in the source tree (`IPaymentRailAdapter`, `ICobolGateway`, `RailSubmissionRequest`, `SubmissionResult`, `SubmissionAck`, `RailNotification`, `LedgerCommandRecord`, `CobolGateway`, `IbmInvoker`). Those types were not invented here.
- `devflow-finance-twin-csharp/excluded/finance-csharp/README.md` (port) — excluded-files note.

## 13. Assertica — 8 files

Assertica is a Haskell assertion language. Only the backend is present in this tree; the cabal file lists modules that are not here. That mismatch is a known issue (section 19), not a silent gap.

- `assertica/CONTRIBUTING.md` (addition) — contributing note.
- `assertica/LICENSE` (addition) — Assertica license file. See section 19 for the BSL-1.0 declaration in the cabal file.
- `assertica/SECURITY.md` (addition) — security note.
- `assertica/assertica.cabal` (addition) — cabal-version 3.0, name `assertica` 0.1.0.0, **license: BSL-1.0**, author Ahmad Ali Parr. Library `exposed-modules` lists ~30 modules (`Assertica.Core.*`, `Assertica.Surface.*`, `Assertica.StdLib.*`, `Assertica.Verify.*`) plus the 4 Backend modules below. Test suite `assertica-tests` lists ~28 test modules under `test/` — that directory is NOT in this tree. **The cabal file as written does not match the tree.**
- `assertica/src/Assertica/Backend/CodeGen.hs` (addition) — backend code generation. Present.
- `assertica/src/Assertica/Backend/Emit.hs` (addition) — backend emission. Present.
- `assertica/src/Assertica/Backend/ProofCompiler.hs` (addition) — backend proof compilation. Present.
- `assertica/src/Assertica/Backend/TermCompiler.hs` (addition) — backend term compilation. Present.
- Not in tree: `Assertica.Core.*`, `Assertica.Surface.*`, `Assertica.StdLib.*`, `Assertica.Verify.*`, and the entire `test/` suite named in the cabal file. The `port/assertica` branch in the other repo is recorded as holding 12 files / 4,796 lines NOT in main (Core modules + `TypeCompiler.hs`) — that work is not in this tree at `25833d7` and is not claimed here.

## 14. Mythos compiler — 22 files

MYTHOS: SymPy × NumPy × Lean 4 Recursive Mathematical Compiler. Added 2026-12-01 as pasted (22 files). No AGPL headers added (files as pasted). Tests 18/18 PASS were recorded at push time (host sympy 1.12 / numpy 1.26.4; project wants sympy ≥1.13, numpy ≥2.0) — NOT re-run in this sift. **This is the zero-python gate failure: 17 `.py` files in the tree.**

- `mythos-compiler/pyproject.toml` (addition, pasted) — name `mythos-compiler` 0.1.0, requires-python ≥3.11, dependencies `sympy>=1.13`, `numpy>=2.0`, pytest `testpaths = ["tests"]`, `pythonpath = ["src"]`.
- `mythos-compiler/src/__init__.py`, `mythos-compiler/src/admission.py`, `mythos-compiler/src/checkpoint_store.py`, `mythos-compiler/src/compiler.py`, `mythos-compiler/src/dependency_graph.py`, `mythos-compiler/src/kernel_verifier.py`, `mythos-compiler/src/lean_codegen.py`, `mythos-compiler/src/lean_parser.py`, `mythos-compiler/src/numerical_engine.py`, `mythos-compiler/src/recursive_lemmas.py`, `mythos-compiler/src/semantic_compressor.py`, `mythos-compiler/src/symbolic_engine.py` (addition, pasted) — 12 source modules.
- `mythos-compiler/tests/test_admission.py`, `mythos-compiler/tests/test_numerical_engine.py`, `mythos-compiler/tests/test_recursive_lemmas.py`, `mythos-compiler/tests/test_semantic_compressor.py`, `mythos-compiler/tests/test_symbolic_engine.py` (addition, pasted) — 5 test suites, 18 tests recorded PASS at push time.
- `mythos-compiler/lean/corpus/AlgebraIdentities.lean`, `mythos-compiler/lean/corpus/PolynomialFamilies.lean`, `mythos-compiler/lean/corpus/RationalChecks.lean` (addition, pasted) — Lean corpus.
- `mythos-compiler/lean/synthesized/MythosSynthesized.lean` (addition, pasted) — synthesized Lean snapshot. The Lean corpus/synthesized files are as pasted (`false_freshman_dream` is intentionally false; the synthesized file is a generated snapshot).
- Transmission note recorded at push time: double underscores stripped in the paste were restored (`from __future__ import annotations`, `def __init__`, `if __name__ == "__main__"`, `src/__init__.py`).

## 15. Dylan Apple Workshop — 17 files

The Dylan Apple Workshop is the Swift front-end frame protocol. License header on the Swift files: `LicenseRef-Sovereign-Leviathan-SL-AGPL3-001`. The frame is pruned to 4 gated opcodes; 5 opcodes are held out of the frame buffer. The live workshop page is a Muse link (Space), not HTML on GitHub — see section 16.

- `dylan-apple-workshop/DylanFrame.swift` (addition) — frame protocol. `DylanOp`: `hello = 0x01`, `updateAvatarPos = 0x0A`, `congestion = 0x0F`, `retireAgent = 0x11`. `DylanFrame`: `agentID`, `op`, `flags`, `seq: UInt16`, `payload`; magic `DYLA` (`0x44 0x59 0x4C 0x41`), `headerSize = 26`, `crcSize = 4`, big-endian seq/payload-length/CRC. `encode`/`decode` with CRC check.
- `dylan-apple-workshop/DylanOpHeld.swift` (addition) — the 5 held opcodes: `0x0B setTitle`, `0x0C setAgentCount`, `0x0D drawWindowFrame`, `0x0E synthesizeGlass`, `0x10 spawnAgent`. Held out of the frame buffer.
- `dylan-apple-workshop/AgentUIState.swift` (addition) — `@MainActor` HUD state; `apply(frame)` handles all 4 gated opcodes.
- `dylan-apple-workshop/AppleRecreationView.swift` (addition) — Apple recreation view.
- `dylan-apple-workshop/DylanClient.swift` (addition) — Dylan client.
- `dylan-apple-workshop/DylanAlphaMining.swift` (addition, commit `25833d7`) — **financial alpha mining on the Dylan opcodes**. Alpha is excess return over a benchmark as an exact rational (`Int64` numerator/denominator, denominator != 0, no floats). Uses ONLY the 4 gated opcodes: `0x01 hello` (register a mining agent, max 3 nodes), `0x0A updateAvatarPos` (report alpha, 16-byte payload = numerator + denominator Int64 big-endian), `0x0F congestion` (shed lowest-alpha report), `0x11 retireAgent` (retire, alpha <= 0). Held `0x10 spawnAgent` NOT used (registration via `0x01 hello`); no held UI opcodes in the file. Admission rule: valid rational only; alpha <= 0 is retired, not mined. **Hard rule (Ahmad, 2026-12-01): do not reintroduce Float/Double, `0x10 spawnAgent`, or `0x0B–0x0E` into this file.** Verified clean at main `25833d7`: zero Float/Double, zero `0x0B–0x0E`, `0x10` appears only in the comment stating it is NOT used. Comparison is by cross-multiplication in Int64; the file notes callers must keep magnitudes small enough that the products do not overflow.
- `dylan-apple-workshop/PatternExtractor.swift` (addition) — pattern extractor.
- `dylan-apple-workshop/CSSParser.swift` (addition) — CSS parser.
- `dylan-apple-workshop/HTMLParser.swift` (addition) — HTML parser.
- `dylan-apple-workshop/UORPrismSnapshot.swift` (addition) — UOR Prism snapshot.
- `dylan-apple-workshop/uor-prism-bg.css` (addition) — UOR prism background CSS.
- `dylan-apple-workshop/DomTweaker.js` (addition) — DOM tweaking script.
- `dylan-apple-workshop/mod_dom_tweak.c` (addition) — C DOM-tweak module (3,446 bytes in the workshop source viewer).
- `dylan-apple-workshop/dom-tweak.conf` (addition) — DOM-tweak configuration.
- `dylan-apple-workshop/chain-link-1-frame-contract.md` (addition) — **Link 1 PASS**: frame contract.
- `dylan-apple-workshop/chain-link-2-mainactor-spring-hud.md` (addition) — **Link 2 PASS**: MainActor spring HUD.
- `dylan-apple-workshop/chain-link-3-metal-mtkview-120fps.md` (addition) — **Link 3 FAIL_GATE_3**: `AvatarRenderer.draw()` never reads `state.avatarTarget`, never writes the 65,536-particle buffer, and never dispatches a compute or render pass; no congestion frame-step shedding. Link 4 did not run.

The current README on main lists 16 Dylan files and omits `DylanAlphaMining.swift`; the tree has 17. That omission is corrected here.

## 16. Voxel and front end — 4 files + the workshop page

No HTML goes on GitHub — C can, HTML never does, unless GitHub Pages is used. The front end is a Muse workshop link, not HTML in this repo.

- `voxel/hb_octree_recall.c` (addition, pasted) — C11 heartbeat voxel recall: synthesizes voxels on a 32×32×32 grid, prints `RECALL` lines (step, amp, voxel, trit, key). Compiles `gcc -O3 -std=c11`, runs exit 0, 6 RECALL lines (re-verified fresh at push time).
- `voxel/hb_sse_streamer.c` (addition, pasted) — zero-dependency C11 POSIX HTTP/1.1 SSE streamer. Binds `127.0.0.1:8088`, serves `/events` as `text/event-stream`, broadcasts each JSONL beat from `hb_octree_recall`. Compiles `gcc -O3 -std=c11 -pthread`.
- `voxel/octree-diagram.jpg` (addition, pasted) — octree diagram (1,320×711).
- `voxel/ecg-waveform.jpg` (addition, pasted) — ECG waveform (1,320×893).

Run order:

```
gcc -O3 -std=c11 voxel/hb_octree_recall.c -o hb_octree_recall
./hb_sse_streamer 8088 ./hb_octree_recall
```

Then open the Muse workshop link. The renderer is the Heartbeat Octree Voxel Recall Renderer (Three.js): beats stream in from the local SSE streamer; the seeded memory anchors light at load; the HUD shows Step, Amp, and Trit, with a recall log of each beat.

The workshop page (Dylan Apple Workshop, premium reconstruction, 2026-12-01 ~03:30 PST): background `#0B0B0B`, minimal nav with the Dylan mark and hamburger, full-viewport hero — "Your Native Intelligence Architecture." — with the real `git clone https://github.com/AHMADALIPARR/sovereign-finance.git` entry point and working copy buttons. Interactive intelligence object: 3D spherical geometry, interconnected lines, cyan-to-violet, translucent particles, slow rotation, responds to Dylan events (drag to rotate, click emits `0x0A`). Sections: Distributed Intelligence / Deterministic Protocol / Native Hardware / Live Runtime / Formal Verification / Developer Documentation. 17-file verbatim source viewer (including `DylanAlphaMining.swift` and `dom-tweak.conf`). Shared with Ahmad's approval (2026-12-01 ~03:32 PST) at `https://muse.ai/s/dylan-apple-workshop-vxf6xrxaxzglgxdxt/OUjXzCJ4AqhWIx2FhU4By2_fgp4SfHA_VDYkDkeBOHg`. Browser demo ran against it (03:31–03:35 PST, cloud browser): page loads (hero, particle mesh, clone command, all six sections); pump run twice with identical results — every frame logs with CRC ok and seq incrementing (`0x0001`–`0x0005`); `0x0A` moves the avatar; `0x11` retires (node count 3 → 2, registry "2 / 3 bound"); copy buttons work. Limits from that demo: `0x01 hello` cannot show a new registration because the page loads at 3/3 bound; congestion opacity drop at levels 1–2 was invisible in the log; Link 3 FAIL_GATE_3 and Link 4 not run remain open; rendered-screenshot visual check was still pending — do NOT claim visual acceptance until those screenshots are inspected. **GitHub Pages: not active.** The workshop page is the candidate for Pages when Ahmad activates it; no live Pages URL is claimed here.

## 17. Treasury, PQ, SMT, Prolog, C, imports — remaining files

- `treasury/zk/circuits/unlambda_circuit.circom` (addition) — ZK circuit (Circom).
- `treasury/zk/upstream-lean/BridgeCorrectness.lean` (addition) — upstream Lean bridge correctness.
- `treasury/zk/upstream-lean/WorkflowStream.lean` (addition) — upstream Lean workflow stream.
- `pq/pq_twin.c` (addition) — post-quantum twin harness (OpenSSL ML-DSA-65 + SLH-DSA-SHA2-192s, `PQTWIN01`/`POLICY01` 112-byte manifest, NAND twin agrees on 48 boolean cases / 6 admit, replay rejected, synthetic ELF fixture not executable). **FLAG: `vm_ok` is a TEST FIXTURE input ("A production adapter must obtain a real verdict").**
- `pq/Makefile` (addition) — PQ build file.
- `smt/Solvency.smt2` (original) — Z3 QF_LRA: transfer conservation + no-overdraft. Result: unsat, unsat. Z3 unsat is a constraint-consistency check only, not a formal proof (recorded assumption).
- `smt/Exposure.smt2` (original) — Z3 QF_NRA: FX round-trip returns start. Result: unsat.
- `prolog/checks.pl` (original) — check runner (QRA, thermal window, receipts, roles, Sedona primes). Run exit 0, "PROLOG: PASS", 29 pass lines, **known_broken_remaining 2**.
- `prolog/snapkitty_proofs.pl` (original) — email Prolog attestation, verbatim. Prime seal fact corrected 2026-11-30 to the true product `525896479052627740771371797072411912900610967452630` (proved by `lean/SF026.lean` `prime_seal_32_value` + independent product + `checks.pl` product_list). Contains the same 2 broken rules as the hkdsl copy (`thermal_window_ordered` / `five_pass` — undefined predicates, repair-ambiguous, still open).
- `c/sf026_ops.c` (original) — SF-026 admission/transition: `qra_route` 0→2→4→1→3→5→5; 48 combinations, valid=6, unchanged=42; parses Prolog `qra_route` facts (requires exactly 6); ELF verdict via `popen` on a RELATIVE path (prints `ELF_VERDICT_UNAVAILABLE` when absent); crypto availability via `popen ldconfig|grep liboqs`; `FULL_ADMISSION = crypto && temporal && elf && accounting && entropy`; denial preserves state. `Makefile` target `sf026-ops` expects `TOTAL=48`, `MLDSA_SLHDSA_AVAILABLE=0`, `FULL_ADMISSION=0`, `DENIAL_PRESERVES_STATE=1`, `SF026_PQ_OK=1`.
- `imports/devflow/schema/schema-extended.sql` (addition) — Devflow import schema.
- `imports/devflow/cobol/ACHRTRN.cbl` (addition) — Devflow COBOL import.

## 18. Verification — verify.sh, Makefile, CI

### 18.1 `verify.sh` (addition, 60 lines)

Tranche-1 only. Every step must run; nothing is claimed green unless it ran. Deferred files are listed in `audit/proof-debt.jsonl` and are NOT compiled here. `set -euo pipefail`.

1. **Zero-python gate:** `find . -name '*.py'` — if any `.py` file is present, FAIL. **Current result: FAIL (17 `.py` files, mythos-compiler).**
2. **Sorry/admit gate (coq, lean, haskell, k):** `grep -rnE '\b(sorry|admit|Admitted|Axiom)\b'` over `coq lean haskell k` (`*.v`, `*.lean`, `*.hs`, `*.k`), excluding lines containing `OPEN`. FAIL if any hit remains.
3. **Coq:** `coqc -Q coq SovereignFinance coq/<File>.v` for `LedgerConservation`, `DoubleEntry`, `HolographicLedger`, `Settlement`, `RoundingBounds`, `NoArbitrage`, `CompoundInterest`, `NetPresentValue`, `BondPricing`, `PutCallParity`, `PortfolioVariance`, `KellyCriterion`.
4. **Lean:** `lean lean/Transfer.lean`, `lean/HKDSL.lean`, `lean/SF024.lean`, `lean/SF025.lean`, `lean/SF026.lean` (core Lean v4.19.0).
5. **Haskell:** `(cd haskell && runghc Check.hs)`.
6. **Prolog:** `(cd prolog && swipl -s checks.pl -g run_checks -t halt)`.
7. **SMT:** `z3 smt/Solvency.smt2`, `z3 smt/Exposure.smt2`; each must output only `unsat`, else FAIL.
8. **Open proof debt (not compiled, listed):** `grep -c '"status":"open"' audit/proof-debt.jsonl`, `grep -c '"status":"closed"' audit/proof-debt.jsonl`.
9. If any step failed: `VERIFY: FAIL`, exit 1. Otherwise `VERIFY: PASS`.

`verify.sh` does NOT compile `hkdsl/` (no Mathlib in this tree), does NOT compile the five open Lean files, and does NOT compile quantabeta, devflow, assertica, mythos-compiler, Dylan, voxel, treasury, or pq. Those are verified separately as recorded in their own READMEs and receipts — or not verified at all, in which case this README says so.

### 18.2 `Makefile` (addition)

Targets: `verify` (coq + lean + haskell + prolog + smt), `coq` (6 files listed — `LedgerConservation`, `DoubleEntry`, `HolographicLedger`, `Settlement`, `RoundingBounds`, `NoArbitrage`; the remaining Coq files are in `verify.sh`, not in this target), `lean` (same 5 files as `verify.sh`), `haskell` (`runghc Check.hs`), `prolog` (`swipl checks.pl`), `smt` (`z3` both files), `clean` (removes `.vo`, `.vos`, `.vok`, `.glob`, `.aux`), `sf026-ops` (builds `c/sf026_ops.c` with `gcc -O2 -Wall -Wextra -Werror`, runs it, greps for the 5 expected lines listed in section 17).

### 18.3 CI

- `.github/workflows/devflow-finance-twin-csharp.yml` — `dotnet build` + `dotnet test` for the C# twin.
- `.github/workflows/quantabeta-core-port.yml` — scoped to `quantabeta-core-port/`.
- No other CI workflow is in this tree at `25833d7`. There is no workflow that runs `verify.sh` end-to-end in this repo; `verify.sh` is a local script.

## 19. Known issues

Stated plainly. Nothing in this section is a surprise to be found later; each item names the file and the exact defect.

1. **Zero-python gate FAILS.** `verify.sh` step 1 fails: 17 `.py` files present (`mythos-compiler/src/` 12 + `mythos-compiler/tests/` 5). The mythos-compiler was added 2026-12-01 by explicit instruction; the gate was NOT disabled. `VERIFY: PASS` cannot be claimed for the tree as it stands.
2. **Current README is weak and wrong in places.** 476 lines / 1,582 words (below the 5,000-word minimum). Its file tree says "310 total" — the tree has 311. Its Dylan list says 16 files and omits `DylanAlphaMining.swift`. Its `hkdsl/` list says "19 files" then "plus related" without naming them. Its `treasury/` entry says "3 files" with no paths. Its `quantabeta-core-port/` entry names only 5 files of 93. This replacement corrects those counts.
3. **`audit/inventory.md` is stale.** Claims 61 files, 8,627 lines, README 171 lines, `proof-debt.jsonl` 26 lines, 17 closed/9 open, 13 receipts. All outdated. Do not cite it.
4. **SF-026 ledger count discrepancy.** `audit/DEBT-LEDGER.md` says SF-026 is "68 of 76 settled" in its "Still open" table and "76/69/7" in `proof-debt.jsonl` (and in the SF-026 note). Unresolved; needs a ledger reconciliation, not a README edit.
5. **ParrFolioAlgebra receipt conflict.** `audit/receipts/sf-parrfolio-algebra.json` claims 500 theorems proved in a trivial model; the file on main (`hkdsl/ParrFolioAlgebra.lean`, 1,430 lines) has 500 defs + 399 axioms + 0 theorems. Ledger update held for Ahmad's call. Do not cite the 500 as proved.
6. **ParrFolio duplicate axioms.** `hkdsl/ParrFolio.lean` and `hkdsl/ParrFolioAlgebra.lean` re-declare the identical 399 axioms in namespace `ParrFolio`; they cannot both be imported into one Lean environment.
7. **QAL sup-norm, not L2.** `hkdsl/QAL.lean` uses the Pi (SUP) norm, not L2, for `QubitState`/`IndividualState`. Its §8 comment still states the false seal while the theorem states the corrected value.
8. **Prolog broken rules, both copies.** `thermal_window_ordered` calls undefined `thermal_window/2`; `five_pass` calls undefined `artifact/1`. Repair is ambiguous; both remain open. The hkdsl copy also carries a FALSE `prime_seal_32` value; only the `prolog/` copy is corrected.
9. **Mythos trust scalar.** The filed value 0.461965 is wrong; the exact sum is 0.461967 (see section 10). Files stating 0.461965 as a field value are stating the filed value, not the true sum.
10. **Dylan Link 3 FAIL_GATE_3, Link 4 not run.** `AvatarRenderer.draw()` never reads `state.avatarTarget`, never writes the 65,536-particle buffer, never dispatches a compute or render pass; no congestion frame-step shedding. See section 15.
11. **GitHub Pages not active.** No live Pages URL verified. Any Pages link must be checked by fetching it after activation.
12. **License variance.** Root is AGPLv3, but: Dylan files use `LicenseRef-Sovereign-Leviathan-SL-AGPL3-001`; `assertica/assertica.cabal` declares `BSL-1.0`; mythos-compiler files carry no AGPL headers; quantabeta files carry `SL-AGPL3-001` headers; `lean/mythos-isolated/MythosCryptanalysis_HoleProof.lean` has no SPDX header. The repo rule is AGPLv3 only (root LICENSE + headers on every file that can take one) — the tree does not currently meet it.
13. **Assertica cabal does not match the tree.** `assertica/assertica.cabal` lists ~30 library modules and ~28 test modules; only 4 Backend `.hs` files are present, and there is no `test/` directory. The `port/assertica` branch holds 12 files / 4,796 lines not in main — not in this tree.
14. **Quantabeta `Verified/Entropy.hs` does not compile.** Kept byte-for-byte; the build uses `Entropy_checked.hs`. See section 11.
15. **Devflow excluded files do not compile.** `excluded/finance-csharp/RtpRailAdapter.cs` references types that do not exist in the source tree. Excluded, not invented — but not compiled.
16. **Devflow as-written behaviours preserved, not repaired.** `JsonExtractField` copies the field name, not the value; `WormStore.LastHash` always returns 64 zeros; `Sha256CompressWat` is a simplified single-round compression, not full SHA-256; Go `gob` is not reproduced wire-for-wire. See section 12.
17. **Quantabeta as-written behaviours preserved.** Prolog `partition_numbers/2` does not return partition numbers for $N \ge 3$; `deligne_hecke_bound` and `trivially_robust_increasing` are false as stated (negations proved). See section 11.
18. **`pq_twin.c` fixture.** `vm_ok` is a test-fixture input, not a real verdict. See section 17.
19. **`c/sf026_ops.c` relative-path ELF verdict.** ELF verdict via `popen` on a relative path; prints `ELF_VERDICT_UNAVAILABLE` when absent. `FULL_ADMISSION` is 0 in the recorded run.
20. **SF-015–SF-019 continuous forms blocked.** No Mathlib MeasureTheory/Probability in core Lean v4.19.0. See section 6.
21. **MythosCryptanalysis hole proof is definitional.** `lean/mythos-isolated/MythosCryptanalysis_HoleProof.lean` fills holes by definition, not cryptanalysis. See section 6.
22. **`lean/mythos-isolated/MythosCryptanalysis.lean` still has sorry.** Its closure is by author attestation only. See section 6.
23. **No full-line sift claim.** This README's sift scope is stated in the header: full-line reads for the files named there, prior full reads for the Coq/Lean/HKDSL core, sampled headers + READMEs for the port trees. It does not claim 311/311 full-line reads.

## 20. Limitations, design philosophy, license

### 20.1 Limitations

- This README does not close any proof obligation. The 6,027 open obligations stay open until genuine kernel-checked proof work (or author attestation for the items the ledger rule allows) discharges them, one item at a time.
- The continuous finance (Black-Scholes PDE, continuous Ito, continuous martingales, continuous risk measures, continuous convex portfolios) is not proved here and cannot be proved in core Lean v4.19.0 as it stands. That is a limitation of the toolchain in this tree, stated in the ledger, not a gap to be filled by rewording.
- The cryptanalytic bounds gestured at by Mythos (HAWK, AES Möbius Bridge, LEA/Serpent, Pauli) are not proved in Lean in this tree. Four are closed by author attestation; the rest are open or field-value identities only.
- The RH obligations (50) and quantum-circuit obligations (5,000) are explicit open ledgers, not results.
- Benchmarks in sections 11–12 are quoted from the port READMEs (with their stated hardware, dates, and toolchains) and were NOT re-measured in this sift.
- The Dylan demo results in section 16 are from the 2026-12-01 03:31–03:35 PST cloud-browser run against the shared workshop link; the rendered-screenshot visual check was still pending at that time.

### 20.2 Design philosophy

- **Exact first.** Money is exact $\mathbb{Q}$; no floats in any value in the tranche-1 core. Where later additions use floats (Mythos `Float` fields, mythos-compiler NumPy), this README says so instead of extending the exactness claim to them.
- **Evidence or silence.** A claim counts when the build, test, or pipeline actually ran, with a receipt, a hash, or a green run to show for it. A restatement settles only the restated proposition. A `True := trivial` cross-reference is a cross-reference, not a proof of the named content.
- **Negative tests are part of the proof.** The Coq files do not only prove the positive statements; they prove the false strengthenings false (`cents_floor_bound_tight`, `compound_not_simple_interest`, `npv_not_undiscounted`, `bond_price_zero_rate_needs_principal`, `port_var_cross_terms_matter`, `qsettle_batch_not_always_zero`, `discounted_parity_not_undiscounted`, `kelly_fraction_outside_not_optimal`). A bound that is not shown tight is not claimed tight.
- **Ports keep behaviour as written.** Where a source panics, returns the wrong value, or states a false claim, the port computes what the source computes (or proves its negation) and says so. Repairing the source silently would falsify the port.
- **No HTML on GitHub.** C can go on GitHub; HTML never does, unless GitHub Pages is used. The front end lives as a Muse workshop link until Pages is activated.
- **Every section labeled, every file labeled.** Numbered `##` sections, 1 through 20. Every file gets its path and its provenance. Nothing unlabeled, no generic intro, no fluff.

### 20.3 License

GNU Affero General Public License, Version 3. Root `LICENSE` is the full canonical AGPLv3 text (661 lines). License variance in the tree is listed in section 19, item 12 — it is not resolved by this README.

### 20.4 References

- Repository: `https://github.com/AHMADALIPARR/sovereign-finance`
- Remote main at sift time: `25833d724fd40d3d51a781695526e66ea9c9264a`
- Authoritative finance ledger (Reimann-Operator): `research/red-functor/sovereign-finance/audit/`
- Workshop page (shared 2026-12-01): `https://muse.ai/s/dylan-apple-workshop-vxf6xrxaxzglgxdxt/OUjXzCJ4AqhWIx2FhU4By2_fgp4SfHA_VDYkDkeBOHg`
- Quantabeta upstream: `https://github.com/SNAPKITTYWEST/quantabeta-core`
- Devflow upstream: `SNAPKITTYWEST/devflow-finance-twin`
- Lean: `https://leanprover.github.io/` — Coq: `https://coq.inria.fr/` — Haskell: `https://www.haskell.org/`

---

*Sift log: `~/workspace/.scratch/sf-full-sift-log.md`. Base: remote main `25833d7`, 311 files, 60,996 lines. This file is NOT pushed. Push only on Ahmad's explicit approval of this exact file.*
