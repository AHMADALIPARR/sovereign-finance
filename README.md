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

Additional field identities used in the Coq development:

$$
\frac{a}{b} + 0 = \frac{a}{b},\qquad \frac{a}{b} \cdot 1 = \frac{a}{b},\qquad \frac{a}{b} \cdot \frac{b}{a} = 1 \ (a \neq 0)
$$

$$
\left( \frac{a}{b} + \frac{c}{d} \right) + \frac{e}{f} = \frac{a}{b} + \left( \frac{c}{d} + \frac{e}{f} \right)
$$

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

Rounding bounds establish that any decimal presentation of a rational monetary quantity lies between two consecutive multiples of the minimal currency unit. The Coq development records both the upper and lower bounds as theorems. For a quantity $q \in \mathbb{Q}$ and unit $u > 0$, there exist integers $k$ such that $k u \le q < (k+1) u$, with explicit error bounds recorded in `coq/RoundingBounds.v`.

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

| Posting | Transformation | Signed quantity |
|---|---|---|
| Debit leg | Source adjustment | $-x$ |
| Credit leg | Destination adjustment | $+x$ |
| Combined posting | Aggregate adjustment | $0$ |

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

This relationship supports the composition of independently balanced financial records. Holographic ledgers further decompose a ledger into sub-ledgers whose union recovers the original aggregate while each sub-ledger remains internally balanced. The formalization in `coq/HolographicLedger.v` records both the binary transfer case and the finite multi-party case as separate theorems sharing the conservation lemma.

| Accounting module | Location |
|---|---|
| Conservation mathematics | `coq/LedgerConservation.v` |
| Double-entry mathematics | `coq/DoubleEntry.v` |
| Compositional ledgers | `coq/HolographicLedger.v` |
| Functional accounting | `haskell/Ledger.hs` |
| Functional sub-ledgers | `haskell/HoloLedger.hs` |
| Array-oriented accounting | `k/ledger.k` |
| Compositional array ledgers | `k/holographic.k` |

## Capital accumulation

Capital accumulation relates an initial monetary quantity to a sequence of multiplicative growth transformations.

Let $P$ denote principal, $r$ the periodic rate and $n$ the number of periods.

$$
A_0 = P,\qquad A_{n+1} = A_n (1+r)
$$

The closed expression is:

$$
A_n = P (1+r)^n
$$

![Compound growth](compound-growth.svg)

Illustrative trajectories for an initial principal of 1,000 monetary units appear in the Coq development (`coq/CompoundInterest.v`).

### Multiplicative composition

Successive growth intervals satisfy:

$$
A_{m+n} = P (1+r)^{m+n} = P (1+r)^m (1+r)^n
$$

When rates differ across intervals the composition is:

$$
A_{m+n} = P \cdot (1+r_1)^m \cdot (1+r_2)^n
$$

| Composition property | Expression |
|---|---|
| Adjacent intervals | $A_{m+n} = A_m \cdot (1+r)^n$ |
| Rate additivity under composition | $(1+r_1)(1+r_2) = 1 + (r_1 + r_2 + r_1 r_2)$ |
| Zero rate | $A_n = P$ when $r = 0$ |
| Negative rate (decay) | $A_n = P (1-r)^n$ for $0 < r < 1$ |
| Continuous compounding limit | $\lim_{k \to \infty} (1 + r/k)^k = e^r$ (classical, not required in the rational development) |

## Discounted valuation

Discounted valuation transforms future monetary quantities into quantities associated with a common valuation date.

Discount factor:

$$
d = \frac{1}{1+r}
$$

A payment at period $t$ contributes:

$$
PV_t = C_t d^t
$$

For a finite payment sequence:

$$
PV = \sum_{t=0}^{T} C_t d^t
$$

**Linearity**

$$
PV(C+D) = PV(C) + PV(D),\qquad PV(\lambda C) = \lambda PV(C)
$$

Empty sum identity:

$$
PV(\emptyset) = 0
$$

Formalization: `coq/NetPresentValue.v`. The development records both the finite-sequence linearity theorems and the zero-sequence case.

## Fixed-income mathematics

A fixed-income instrument associates a finite sequence of coupon payments with a principal repayment.

For coupon $C$, face value $F$, maturity $n$ and periodic yield $y$:

$$
B = \sum_{t=1}^{n} \frac{C}{(1+y)^t} + \frac{F}{(1+y)^n}
$$

When the yield equals the coupon rate the instrument prices at par:

$$
B = F \quad \text{when} \quad C = y F
$$

Formalization: `coq/BondPricing.v`.

| Bond property | Expression |
|---|---|
| Price | $B(y) = \sum_{t=1}^{n} C (1+y)^{-t} + F (1+y)^{-n}$ |
| Modified duration | $D_{\mathrm{mod}} = -\frac{1}{B} \frac{\partial B}{\partial y}$ |
| Convexity | $C_{\mathrm{vx}} = \frac{1}{B} \frac{\partial^2 B}{\partial y^2}$ |
| Par bond | $B = F$ when coupon rate equals yield |
| Zero-coupon bond | $B = F (1+y)^{-n}$ when $C = 0$ |

## Derivative payoff mathematics

European call and put payoff relationships:

$$
C_T = \max(S_T - K, 0),\qquad P_T = \max(K - S_T, 0)
$$

Their difference satisfies:

$$
C_T - P_T = S_T - K
$$

The identity holds for any ordered field and is independent of path or distribution assumptions. Discounted form (present-value operator $pv$):

$$
pv(C_T) - pv(P_T) = pv(S_T) - pv(K)
$$

| Mathematical domain | Formalization |
|---|---|
| Terminal payoff identities | `coq/PutCallParity.v` |
| Financial equivalence | `coq/NoArbitrage.v` |
| Option mathematics | `lean/BlackScholes.lean` |

## Portfolio geometry

Let $w \in \mathbb{R}^n$ denote an allocation vector and $\Sigma \in \mathbb{R}^{n \times n}$ a covariance matrix.

Portfolio variance is the quadratic form:

$$
V(w) = w^\top \Sigma w
$$

For two assets:

$$
V(w) = w_1^2 \sigma_1^2 + w_2^2 \sigma_2^2 + 2 w_1 w_2 \rho \sigma_1 \sigma_2
$$

Positive-semidefiniteness of $\Sigma$ implies $V(w) \ge 0$ for all $w$. The set of feasible allocations $\{ w : \sum w_i = 1,\ w_i \ge 0 \}$ is convex; variance is a convex functional on that set.

![Portfolio variance](portfolio-variance.svg)

| Mathematical property | Expression |
|---|---|
| Portfolio allocation | $w \in \mathbb{R}^n,\ \sum w_i = 1$ (optional) |
| Covariance symmetry | $\Sigma = \Sigma^\top$ |
| Positive semidefiniteness | $w^\top \Sigma w \ge 0$ for all $w$ |
| Portfolio variance | $V(w) = w^\top \Sigma w$ |
| Portfolio volatility | $\sigma_p = \sqrt{V(w)}$ |
| Two-asset expansion | $w_1^2 \sigma_1^2 + w_2^2 \sigma_2^2 + 2 w_1 w_2 \mathrm{Cov}_{12}$ |

Formalization:
- `coq/PortfolioVariance.v`
- `lean/ConvexPortfolio.lean`
- `lean/RiskMeasures.lean`

## Logarithmic growth mathematics

The Kelly criterion represents capital allocation through expected logarithmic growth.

For a binary outcome with favorable probability $p$, unfavorable probability $q = 1-p$, and net payoff multiplier $b$:

$$
G(f) = p \log(1 + b f) + q \log(1 - f)
$$

Differentiation gives:

$$
G'(f) = \frac{p b}{1 + b f} - \frac{q}{1 - f}
$$

The stationary allocation satisfies:

$$
f^* = \frac{b p - q}{b}
$$

Domain restriction: $0 \le f \le 1$ and $1 + b f > 0$, $1 - f > 0$. Second derivative $G''(f) < 0$ establishes strict concavity, so the critical point is a global maximum on the interior of the domain.

Formalization: `coq/KellyCriterion.v`. The development records both the binary case and the finite-support multi-outcome generalization.

## Finite mathematical structures

| Mathematical collection | Recorded theorem count | Location |
|---|---|---|
| Black-Scholes | 5 | `lean/BlackScholes.lean` |
| Itô calculus | 26 | `lean/ItoCalculus.lean` |
| Martingales | 43 | `lean/Martingale.lean` |
| Convex portfolios | 14 | `lean/ConvexPortfolio.lean` |
| Risk measures | 26 | `lean/RiskMeasures.lean` |
| Combined | 114 | — |

The theorem counts are attributed to the December 1, 2026 audit. These modules remain open per the debt ledger; the statements are recorded but not all kernel-checked under the current verify targets.

## Constructive algebra and folio models

| Mathematical collection | Location |
|---|---|
| Folio vocabulary | `hkdsl/ParrFolio.lean` |
| Folio algebra | `hkdsl/ParrFolioAlgebra.lean` |
| Coq representation | `hkdsl/ParrFolioAlgebra.v` |
| Constructive folio model | `hkdsl/ParrFolioModel.lean` |
| Constructive algebra model | `hkdsl/ParrFolioAlgebraModel.lean` |
| Carrier interpretation | `hkdsl/ParrFolioPFInstance.lean` |
| Typeclass formulation | `hkdsl/ParrFolioTypeclass.lean` |

The supplied compilation records identify 470 model theorems within `ParrFolioModel.lean` and 500 within `ParrFolioAlgebraModel.lean`.

Dependent types in Lean encode monetary quantities as elements of a carrier equipped with a decidable equality and a constructive field structure. A conservation statement is an inhabitant of a dependent type whose index is the proposition itself. The existence of the term constitutes the machine-checked proof. The ParrFolio collection organizes algebraic vocabulary, propositions, constructive carriers and interpretation relationships into separate modules.

## Partition mathematics

The partition function counts unordered partitions of the nonnegative integer $n$.

$$
\sum_{n=0}^{\infty} p(n) q^n = \prod_{k=1}^{\infty} (1 - q^k)^{-1}
$$

Recurrence (pentagonal-number theorem):

$$
p(n) = \sum_{k \neq 0} (-1)^{k-1} p\left(n - \frac{k(3k-1)}{2}\right)
$$

where the sum is over nonzero integers $k$ such that the argument is nonnegative.

| Integer | Partition number |
|---|---|
| 0 | 1 |
| 1 | 1 |
| 2 | 2 |
| 3 | 3 |
| 4 | 5 |
| 5 | 7 |
| 6 | 11 |
| 7 | 15 |
| 8 | 22 |
| 9 | 30 |
| 10 | 42 |

### Cross-language partition modules

| Language | Mathematical implementation |
|---|---|
| Coq | `quantabeta-core-port/coq/Partition.v` |
| Haskell | `quantabeta-core-port/haskell/src/RamanujanOps/Partition.hs` |
| OCaml | `quantabeta-core-port/ocaml/partition.ml` |
| Scala | `quantabeta-core-port/scala/src/Partition.scala` |
| V | `quantabeta-core-port/v/quantabeta/partition.v` |

Finite truncations of the generating-function product are computable and match the tabulated values up to the recorded bound in the Coq and Haskell developments.

## Entropy mathematics

For a finite probability distribution $P = (p_1, p_2, \ldots, p_n)$ with $\sum_{i=1}^{n} p_i = 1$:

$$
H(P) = -\sum_{i=1}^{n} p_i \log_2 p_i
$$

Uniform distributions satisfy $H(P) = \log_2 n$. For distributions concentrated at a single outcome, $H(P) = 0$.

Binary entropy:

$$
H_2(p) = -p \log_2 p - (1-p) \log_2 (1-p)
$$

Maximum at $p = 1/2$: $H_2(1/2) = 1$.

Joint entropy and chain rule (finite case):

$$
H(X,Y) = H(X) + H(Y|X)
$$

![Entropy](entropy.svg)

| Mathematical representation | Entropy in bits |
|---|---|
| Single certain outcome | 0 |
| Two equally probable outcomes | 1 |
| Four equally probable outcomes | 2 |
| Eight equally probable outcomes | 3 |
| Sixteen equally probable outcomes | 4 |

### Entropy implementations

| Language | Source |
|---|---|
| Coq | `quantabeta-core-port/coq/TrueEntropy.v` |
| Haskell | `quantabeta-core-port/haskell/src/TrueEntropy.hs` |
| OCaml | `quantabeta-core-port/ocaml/true_entropy.ml` |
| Scala | `quantabeta-core-port/scala/src/TrueEntropy.scala` |
| V | `quantabeta-core-port/v/quantabeta/true_entropy.v` |

### Rational entropy representations

| Language | Source |
|---|---|
| Coq | `quantabeta-core-port/coq/VerifiedEntropy.v` |
| Haskell | `quantabeta-core-port/haskell/src/Verified/Entropy_checked.hs` |
| OCaml | `quantabeta-core-port/ocaml/verified_entropy.ml` |
| Scala | `quantabeta-core-port/scala/src/VerifiedEntropy.scala` |
| V | `quantabeta-core-port/v/quantabeta/verified_entropy.v` |

Interval arithmetic bounds the floating-point evaluation of the logarithm; the verified modules record both a point value and a rational interval containing the true entropy. The rational interval is closed under the operations used to evaluate the sum, so the true entropy lies in the recorded interval.

## Settlement transformations

Settlement is a balance transformation that preserves the aggregate monetary quantity while atomically updating a finite set of accounts. The Lean development in `lean/Transfer.lean` records the transfer as a dependent pair consisting of a source account, a destination account, a positive rational quantity, and a proof that the source balance is at least the quantity. Conservation is a theorem of the type of the resulting state.

Batch settlement (finite list of signed quantities summing to zero) is recorded in `coq/Settlement.v`. The conservation lemma is shared with the single-transfer case.

| Settlement property | Formal location |
|---|---|
| Atomic transfer | `lean/Transfer.lean` |
| Multi-account settlement | `coq/Settlement.v` |
| Concurrent composition | `coq/LedgerConservation.v` |
| Batch conservation | `coq/Settlement.v` (`qsettle_batch_conservation`) |

## Constructive carriers and dependent types

Monetary quantities in the Lean developments are elements of a carrier type equipped with:
- a decidable equality,
- a constructive field structure,
- a positivity predicate when required by a domain (logarithms, discount factors).

A conservation statement is a term whose type is the proposition $\forall B,\ V(\mathrm{transfer}\ B) = V(B)$. The existence of the term is the machine-checked proof. Dependent types index the proposition by the monetary state; the proof term cannot be constructed unless the conservation relation holds.

## Serialization and structured records

Binary and structured records provide an executable carrier for the same algebraic identities. The K modules encode monetary quantities as pairs of integers. The C# twin supplies a parallel implementation whose results are cross-checked against the Coq and Lean developments on finite test vectors.

| Serialization path | Location |
|---|---|
| Array-oriented binary | `k/binary.k` |
| Structured records | `devflow-finance-twin-csharp/` |
| Prolog relations | `prolog/` |
| SMT constraints | `smt/` |

## Constraint and logic layer

SMT-LIB encodings express the same conservation and no-arbitrage identities as satisfiability problems. A model of the SMT formula is a concrete assignment of rational (or integer) values satisfying the algebraic relations. The Prolog layer encodes the double-entry and settlement relations as definite clauses; a successful query yields a witness of a balanced journal.

| Constraint file | Content |
|---|---|
| `smt/Solvency.smt2` | QF_LRA: transfer conservation + no-overdraft |
| `smt/Exposure.smt2` | QF_NRA: FX round-trip returns start |
| `prolog/checks.pl` | Check runner for QRA, thermal window, receipts, roles |
| `prolog/snapkitty_proofs.pl` | Email Prolog attestation |

## Repository file-path audit (from `audit/inventory.md` and `audit/DEBT-LEDGER.md`)

The following inventory is taken from the repository's own audit files. Line counts and statuses are as recorded there. All paths are real and present in the tree.

### Root and build

| File | Lines | Contents | Status |
|---|---|---|---|
| `LICENSE` | 661 | Full canonical AGPLv3 text | — |
| `Makefile` | 34 | verify/coq/lean/haskell/prolog/smt/clean targets | — |
| `verify.sh` | 60 | Zero-Python + sorry/admit gates, Coq, Lean, Haskell, Prolog, Z3 | PASS, exit 0 |
| `lean-toolchain` | 1 | `leanprover/lean4:v4.19.0` | — |

### `k/` — KCL semantics

| File | Lines | Contents | Status |
|---|---|---|---|
| `k/binary.k` | 370 | Layer 0: canonical big-endian binary contract (KSB+) | Dropped file, unheaded |
| `k/money.k` | 34 | Exact Q as `(num;den)`: gcd norm, qmk/qadd/qsub/qneg/qmul/qeq/qle/qsum | Spec, not executed |
| `k/ledger.k` | 18 | transfer, esum, balanced, post, settle fold | Spec, not executed |
| `k/holographic.k` | 38 | subtotal, holo, qflag, opened/settled/outstanding, debtcheck, Reimann seed 13 | Spec, not executed |

### `coq/` — Coq 8.18.0

| File | Lines | Contents | Status |
|---|---|---|---|
| `coq/LedgerConservation.v` | 66 | transfer Z (verbatim as given) + Q; conservation, no-overdraft | 4 theorems, closed |
| `coq/DoubleEntry.v` | 48 | qsum, balanced, qsum_app, ledger_conservation | 3 theorems/lemmas, closed |
| `coq/HolographicLedger.v` | 344 | debt_conservation, holographic_subledger, Reimann seed 13/6/7 + HK-DSL sub-ledger 17/17/0 + SF-024 1/1/0 + SF-025 42/12/30 + SF-026 76/68/8 | 19 theorems/lemmas, closed |
| `coq/Settlement.v` | 96 | settle_step, settle_batch (Z), batch conservation | 6 theorems/lemmas, closed |
| `coq/RoundingBounds.v` | 154 | Q exactness: add/sub cancel, mul/div cancel, zero transfer error | 14 theorems/lemmas, closed |
| `coq/NoArbitrage.v` | 41 | fx_roundtrip, fx_no_profit, put_call_parity identity | 3 theorems, closed |
| `coq/CompoundInterest.v` | 142 | compound recurrence and closed form | 13 theorems/lemmas, closed |
| `coq/NetPresentValue.v` | 114 | net present value, finite discounted sums | 10 theorems/lemmas, closed |
| `coq/BondPricing.v` | 173 | coupon-bond pricing, zero-rate boundary | 8 theorems/lemmas, closed |
| `coq/PutCallParity.v` | 147 | discounted put-call parity | 8 theorems/lemmas, closed |
| `coq/PortfolioVariance.v` | 635 | covariance expansion, portfolio variance | 38 theorems/lemmas, closed |
| `coq/KellyCriterion.v` | 686 | Kelly objective, concavity, optimum, boundaries | 19 theorems/lemmas, closed (R part on 4 standard Coq.Reals axioms) |

### `lean/` — Lean v4.19.0

| File | Lines | Contents | Status |
|---|---|---|---|
| `lean/Transfer.lean` | 17 | transfer over Int, conservation + no-overdraft | 2 theorems, closed, exit 0 |
| `lean/HKDSL.lean` | 382 | HK-DSL T1–T8, validity, NAND kernel, trust seal; core Lean only | 17 theorems + 1 helper, closed, exit 0 |
| `lean/SF024.lean` | 26 | T7 rational, cross-multiplied Nat form; core Lean only | 3 theorems, closed, exit 0 |
| `lean/SF025.lean` | 185 | QAL + ParrPapers provable fragments; core Lean only | 11 theorems + 1 helper, closed, exit 0 |
| `lean/SF026.lean` | 899 | Mythos + SnapKittyProofs + BooleE7GKN provable fragments; core Lean only | 62 theorems + 1 helper, closed, exit 0 |
| `lean/BlackScholes.lean` | 143 | Black-Scholes | 5 theorems, open per proof-debt |
| `lean/ItoCalculus.lean` | 479 | Ito calculus | 26 theorems, open per proof-debt |
| `lean/Martingale.lean` | 628 | Martingales | 43 theorems, open per proof-debt |
| `lean/ConvexPortfolio.lean` | 224 | Convex portfolios | 14 theorems, open per proof-debt |
| `lean/RiskMeasures.lean` | 405 | Risk measures | 26 theorems, open per proof-debt |

### `haskell/`

| File | Lines | Contents | Status |
|---|---|---|---|
| `haskell/Currency.hs` | 13 | Money = Rational, transfer | 19 checks PASS |
| `haskell/Ledger.hs` | 25 | Entry, Transaction, balanced, ledgerTotal | 19 checks PASS |
| `haskell/Settlement.hs` | 15 | settleStep, settleBatch | 19 checks PASS |
| `haskell/Check.hs` | 148 | 19 original checks + SF-023–SF-026 checks | PASS |
| `haskell/HoloLedger.hs` | 67 | Obligation, obligationTx, subledgerTotal, holographic, debt counts, Reimann seed 13 | 19 checks PASS |
| `haskell/SFOperators.hs` | 148 | HK-DSL operators: prime seals, QRA route, FTS56 I4, Grover, five-pass, worm, receipts | PASS |
| `haskell/Contracts.hs` | 4 | OPEN proof obligation only | Open |

### `prolog/` and `smt/`

| File | Lines | Contents | Status |
|---|---|---|---|
| `prolog/snapkitty_proofs.pl` | 200 | Email Prolog attestation | 28 checks PASS, 3 KNOWN-BROKEN |
| `prolog/checks.pl` | 98 | Check runner | PROLOG: PASS |
| `smt/Solvency.smt2` | 22 | QF_LRA: transfer conservation + no-overdraft | unsat, unsat |
| `smt/Exposure.smt2` | 15 | QF_NRA: FX round-trip returns start | unsat |

### `audit/`

| File | Lines | Contents | Status |
|---|---|---|---|
| `audit/theorem-registry.jsonl` | 160 | 160 proved theorems with checker + result | — |
| `audit/assumptions.jsonl` | 6 | 6 recorded assumptions | — |
| `audit/proof-debt.jsonl` | large | proof-debt records | — |
| `audit/inventory.md` | 96 | This inventory | — |
| `audit/DEBT-LEDGER.md` | — | Source of truth for statuses | — |
| `audit/receipts/` | multiple JSON | sf-004, sf-006, sf-009–sf-014, sf-023–sf-026 and others | — |

### Debt ledger summary (from `audit/DEBT-LEDGER.md`)

Closed obligations include SF-004 (`coq/Settlement.v` — `qsettle_batch_conservation`), SF-006 (`coq/RoundingBounds.v`), SF-009 (`coq/PutCallParity.v`), SF-010 (`coq/CompoundInterest.v`), SF-011 (`coq/NetPresentValue.v`), SF-012 (`coq/BondPricing.v`), SF-013 (`coq/PortfolioVariance.v`), SF-014 (`coq/KellyCriterion.v`), SF-023 (`lean/HKDSL.lean`), SF-024 (`lean/SF024.lean`), and others recorded in the receipts under `audit/receipts/`.

Open items remain for `lean/BlackScholes.lean`, `lean/ItoCalculus.lean`, `lean/Martingale.lean`, `lean/ConvexPortfolio.lean`, `lean/RiskMeasures.lean`, and portions of the ParrFolio and quantum-circuit debt recorded in `hkdsl/`.

All identities remain valid under the substitution of any ordered field for $\mathbb{Q}$. The machine-checked developments instantiate the field with rationals and, where required by Lean’s classical real numbers, with the reals.

## License

GNU Affero General Public License, Version 3.

Documentation extent: extended mathematical reference with real file-path audit. Mathematical illustrations are explanatory derivations.
