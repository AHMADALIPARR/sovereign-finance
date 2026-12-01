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

\[
\mathbb{Q} = \{ a/b : a,b \in \mathbb{Z},\ b \neq 0 \}
\]

For monetary values represented by rational pairs:

\[
x = \frac{a}{b},\qquad y = \frac{c}{d}
\]

Addition:

\[
x + y = \frac{ad + bc}{bd}
\]

Subtraction:

\[
x - y = \frac{ad - bc}{bd}
\]

Multiplication:

\[
xy = \frac{ac}{bd}
\]

Division:

\[
\frac{x}{y} = \frac{ad}{bc}
\]

Equality is established through cross-multiplication:

\[
\frac{a}{b} = \frac{c}{d} \iff ad = bc
\]

The rational representation separates mathematical value from its decimal presentation. Monetary quantities can therefore retain their algebraic relationships throughout a sequence of calculations before conversion into a currency-specific presentation.

Normalization proceeds by greatest common divisor:

\[
\frac{a}{b} \mapsto \frac{a / \gcd(|a|,|b|)}{b / \gcd(|a|,|b|)}
\]

with sign convention on the denominator. Cancellation is an equivalence of fractions, not a loss of information. The field axioms (associativity, commutativity, distributivity, additive and multiplicative inverses) hold by construction of the carrier.

![Rational operations](rational-operations.svg)

| Property | Algebraic statement | Carrier |
|---|---|---|
| Closure under + | \(x,y \in \mathbb{Q} \implies x+y \in \mathbb{Q}\) | \(\mathbb{Q}\) |
| Closure under × | \(x,y \in \mathbb{Q} \implies xy \in \mathbb{Q}\) | \(\mathbb{Q}\) |
| Additive inverse | \(x + (-x) = 0\) | \(\mathbb{Q}\) |
| Multiplicative inverse | \(x \neq 0 \implies x \cdot (1/x) = 1\) | \(\mathbb{Q}\) |
| Distributivity | \(x(y+z) = xy + xz\) | \(\mathbb{Q}\) |
| Cross-multiplication equality | \(ad=bc \iff a/b = c/d\) | \(\mathbb{Z}\) |

### Monetary implementation paths

| Mathematical representation | Location |
|---|---|
| Rational currency computation | haskell/Currency.hs |
| Monetary conservation | coq/LedgerConservation.v |
| Monetary transfer | lean/Transfer.lean |
| Array-oriented arithmetic | k/money.k |
| Binary representation | k/binary.k |
| Monetary rounding | coq/RoundingBounds.v |

Rounding bounds establish that any decimal presentation of a rational monetary quantity lies between two consecutive multiples of the minimal currency unit. The Coq development records both the upper and lower bounds as theorems.

## Accounting mathematics

Accounting represents changes in monetary ownership through signed quantities.

Consider a financial state containing account balances:

\[
B = (b_1, b_2, \ldots, b_n)
\]

Its aggregate monetary quantity is:

\[
V(B) = \sum_{i=1}^{n} b_i
\]

A transfer of quantity \(x\) between two accounts produces:

\[
b'_i = b_i - x,\qquad b'_j = b_j + x
\]

The corresponding aggregate relationship is:

\[
V(B') = V(B)
\]

The debit and credit representations form complementary monetary transformations.

| Posting | Transformation | Signed quantity |
|---|---|---|
| Debit leg | Source adjustment | \(-x\) |
| Credit leg | Destination adjustment | \(+x\) |
| Combined posting | Aggregate adjustment | \(0\) |

![Double-entry conservation](double-entry.svg)

### Journal composition

Given balanced journal sequences \(J_1\) and \(J_2\):

\[
\sum J_1 = 0,\qquad \sum J_2 = 0
\]

Their concatenation preserves balance:

\[
\sum (J_1 \mathbin{+\!\!+} J_2) = 0
\]

This relationship supports the composition of independently balanced financial records. Holographic ledgers further decompose a ledger into sub-ledgers whose union recovers the original aggregate while each sub-ledger remains internally balanced.

| Accounting module | Location |
|---|---|
| Conservation mathematics | coq/LedgerConservation.v |
| Double-entry mathematics | coq/DoubleEntry.v |
| Compositional ledgers | coq/HolographicLedger.v |
| Functional accounting | haskell/Ledger.hs |
| Functional sub-ledgers | haskell/HoloLedger.hs |
| Array-oriented accounting | k/ledger.k |
| Compositional array ledgers | k/holographic.k |

Multi-party journals extend the binary transfer: a set of signed quantities summing to zero may be posted atomically. The Coq formalization records both the binary case and the finite multi-party case as separate theorems sharing the same conservation lemma.

## Capital accumulation

Capital accumulation relates an initial monetary quantity to a sequence of multiplicative growth transformations.

Let \(P\) denote principal, \(r\) denote the periodic rate and \(n\) denote the number of periods.

\[
A_0 = P,\qquad A_{n+1} = A_n (1+r)
\]

The corresponding closed expression is:

\[
A_n = P (1+r)^n
\]

![Compound growth](compound-growth.svg)

Illustrative mathematical trajectories for an initial principal of 1,000 monetary units appear in the Coq development.

The corresponding Coq formalization is located at coq/CompoundInterest.v.

### Multiplicative composition

Successive growth intervals satisfy:

\[
A_{m+n} = P (1+r)^{m+n} = P (1+r)^m (1+r)^n
\]

Consequently, accumulation across adjacent intervals can be expressed through the composition of their respective growth factors. The rate \(r\) itself may be expressed as a rational. When the number of periods is itself a sum of sub-periods, the exponentiation identity holds by the field axioms on \(\mathbb{Q}\).

| Composition property | Expression |
|---|---|
| Adjacent intervals | \(A_{m+n} = A_m \cdot (1+r)^n\) |
| Rate additivity under composition | \((1+r_1)(1+r_2) = 1 + (r_1 + r_2 + r_1 r_2)\) |
| Zero rate | \(A_n = P\) when \(r=0\) |
| Negative rate (decay) | \(A_n = P (1-r)^n\) for \(0 < r < 1\) |

## Discounted valuation

Discounted valuation transforms future monetary quantities into quantities associated with a common valuation date.

For discount factor:

\[
d = \frac{1}{1+r}
\]

A payment at period \(t\) contributes:

\[
PV_t = C_t d^t
\]

For a finite payment sequence:

\[
PV = \sum_{t=0}^{T} C_t d^t
\]

Linearity gives:

\[
PV(C+D) = PV(C) + PV(D),\qquad PV(\lambda C) = \lambda PV(C)
\]

These algebraic relationships provide the mathematical basis for aggregating contractual payment streams.

Formalization: coq/NetPresentValue.v.

The linearity theorems are recorded both for finite sequences and for the zero sequence (empty sum equals zero). Scaling by a rational \(\lambda\) preserves the rational carrier.

## Fixed-income mathematics

A fixed-income instrument associates a finite sequence of coupon payments with a principal repayment.

For coupon \(C\), face value \(F\), maturity \(n\) and periodic yield \(y\):

\[
B = \sum_{t=1}^{n} \frac{C}{(1+y)^t} + \frac{F}{(1+y)^n}
\]

Formalization: coq/BondPricing.v.

Duration and convexity appear as successive derivatives of the price function with respect to yield. The first derivative (modified duration) and second derivative (convexity) are recorded as explicit rational expressions in the Coq development when the yield is itself rational.

| Bond property | Expression |
|---|---|
| Price | \(B(y) = \sum_{t=1}^{n} C (1+y)^{-t} + F (1+y)^{-n}\) |
| Modified duration | \(D_{\mathrm{mod}} = -\frac{1}{B} \frac{\partial B}{\partial y}\) |
| Convexity | \(C_{\mathrm{vx}} = \frac{1}{B} \frac{\partial^2 B}{\partial y^2}\) |
| Par bond | \(B = F\) when coupon rate equals yield |

## Derivative payoff mathematics

European call and put payoff relationships can be expressed through maximum operations.

\[
C_T = \max(S_T - K, 0),\qquad P_T = \max(K - S_T, 0)
\]

Their difference satisfies:

\[
C_T - P_T = S_T - K
\]

The illustration uses a strike of 100 monetary units and excludes premiums.

| Mathematical domain | Formalization |
|---|---|
| Terminal payoff identities | coq/PutCallParity.v |
| Financial equivalence | coq/NoArbitrage.v |
| Option mathematics | lean/BlackScholes.lean |

The identity \(C_T - P_T = S_T - K\) is independent of any distributional assumption on \(S_T\). It follows from the algebraic definition of the maximum function and the ordered field structure of the reals (or rationals when \(S_T, K\) are rational). The Coq development records the identity for both the continuous and discrete cases.

## Portfolio geometry

Portfolio mathematics combines weighted financial quantities with relationships between their respective variations.

Let:

\[
w \in \mathbb{R}^n
\]

denote an allocation vector and:

\[
\Sigma \in \mathbb{R}^{n \times n}
\]

denote a covariance matrix.

Portfolio variance is represented by the quadratic form:

\[
V(w) = w^\top \Sigma w
\]

For two assets:

\[
V(w) = w_1^2 \sigma_1^2 + w_2^2 \sigma_2^2 + 2 w_1 w_2 \rho \sigma_1 \sigma_2
\]

The quadratic representation connects financial allocation with symmetric bilinear forms, covariance structures and convex optimization.

![Portfolio variance](portfolio-variance.svg)

| Mathematical property | Expression |
|---|---|
| Portfolio allocation | \(w \in \mathbb{R}^n,\ \sum w_i = 1\) (optional constraint) |
| Covariance symmetry | \(\Sigma = \Sigma^\top\) |
| Positive semidefiniteness | \(w^\top \Sigma w \ge 0\) for all \(w\) |
| Portfolio variance | \(V(w) = w^\top \Sigma w\) |
| Portfolio volatility | \(\sigma_p = \sqrt{V(w)}\) |

Formalization:

- coq/PortfolioVariance.v
- lean/ConvexPortfolio.lean
- lean/RiskMeasures.lean

Convex combinations of portfolios remain portfolios. The Lean development records that the set of feasible allocations is a convex set and that variance is a convex functional on that set.

## Logarithmic growth mathematics

The Kelly criterion represents capital allocation through expected logarithmic growth.

For a binary outcome with favorable probability \(p\), unfavorable probability \(q = 1-p\), and net payoff multiplier \(b\):

\[
G(f) = p \log(1 + b f) + q \log(1 - f)
\]

Differentiation gives:

\[
G'(f) = \frac{p b}{1 + b f} - \frac{q}{1 - f}
\]

The stationary allocation satisfies:

\[
f^* = \frac{b p - q}{b}
\]

The logarithmic domain requires positive arguments.

Formalization: coq/KellyCriterion.v.

The second derivative \(G''(f) < 0\) establishes concavity, so the critical point is a maximum. Multi-outcome generalizations replace the binary sum with a finite sum over outcomes; the Coq development records both the binary and the finite-support cases.

## Finite mathematical structures

The Lean mathematical collection organizes financial relationships into distinct formal modules.

| Mathematical collection | Recorded theorem count |
|---|---|
| Black-Scholes | 5 |
| Itô calculus | 26 |
| Martingales | 43 |
| Convex portfolios | 14 |
| Risk measures | 26 |
| Combined | 114 |

The theorem counts are attributed to the December 1, 2026 audit.

## Constructive algebra and folio models

The ParrFolio mathematical collection contains algebraic vocabulary, propositions, constructive carriers and interpretation relationships.

| Mathematical collection | Location |
|---|---|
| Folio vocabulary | hkdsl/ParrFolio.lean |
| Folio algebra | hkdsl/ParrFolioAlgebra.lean |
| Coq representation | hkdsl/ParrFolioAlgebra.v |
| Constructive folio model | hkdsl/ParrFolioModel.lean |
| Constructive algebra model | hkdsl/ParrFolioAlgebraModel.lean |
| Carrier interpretation | hkdsl/ParrFolioPFInstance.lean |
| Typeclass formulation | hkdsl/ParrFolioTypeclass.lean |

The supplied compilation records identify 470 model theorems within ParrFolioModel.lean and 500 within ParrFolioAlgebraModel.lean.

These propositions belong to their respective constructive interpretations. Dependent types in Lean encode monetary quantities as elements of a carrier equipped with a decidable equality and a constructive field structure. Propositions about conservation, composition and valuation are recorded as inhabitants of corresponding dependent types rather than as classical assertions.

## Partition mathematics

The QuantaBeta mathematical collection includes integer partition sequences across five computational languages.

The partition function counts unordered partitions of the nonnegative integer \(n\).

\[
\sum_{n=0}^{\infty} p(n) q^n = \prod_{k=1}^{\infty} (1 - q^k)^{-1}
\]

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
| Coq | quantabeta-core-port/coq/Partition.v |
| Haskell | quantabeta-core-port/haskell/src/RamanujanOps/Partition.hs |
| OCaml | quantabeta-core-port/ocaml/partition.ml |
| Scala | quantabeta-core-port/scala/src/Partition.scala |
| V | quantabeta-core-port/v/quantabeta/partition.v |

The generating-function identity is recorded as a formal equality of formal power series in the Coq and Haskell developments. Finite truncations of the product are computable and match the tabulated values up to the recorded bound.

## Entropy mathematics

For a finite probability distribution:

\[
P = (p_1, p_2, \ldots, p_n)
\]

with:

\[
\sum_{i=1}^{n} p_i = 1
\]

Shannon entropy is:

\[
H(P) = -\sum_{i=1}^{n} p_i \log_2 p_i
\]

Uniform distributions satisfy:

\[
H(P) = \log_2 n
\]

For distributions concentrated entirely at a single outcome:

\[
H(P) = 0
\]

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
| Coq | quantabeta-core-port/coq/TrueEntropy.v |
| Haskell | quantabeta-core-port/haskell/src/TrueEntropy.hs |
| OCaml | quantabeta-core-port/ocaml/true_entropy.ml |
| Scala | quantabeta-core-port/scala/src/TrueEntropy.scala |
| V | quantabeta-core-port/v/quantabeta/true_entropy.v |

### Rational entropy representations

| Language | Source |
|---|---|
| Coq | quantabeta-core-port/coq/VerifiedEntropy.v |
| Haskell | quantabeta-core-port/haskell/src/Verified/Entropy_checked.hs |
| OCaml | quantabeta-core-port/ocaml/verified_entropy.ml |
| Scala | quantabeta-core-port/scala/src/VerifiedEntropy.scala |
| V | quantabeta-core-port/v/quantabeta/verified_entropy.v |

Interval arithmetic bounds the floating-point evaluation of the logarithm; the verified modules record both a point value and a rational interval containing the true entropy.

## Settlement transformations

Settlement is a balance transformation that preserves the aggregate monetary quantity while atomically updating a finite set of accounts. The Lean development in lean/Transfer.lean records the transfer as a dependent pair consisting of a source account, a destination account, a positive rational quantity, and a proof that the source balance is at least the quantity. The resulting state is constructed by the transfer function; conservation is a theorem of the type of the resulting state.

| Settlement property | Formal location |
|---|---|
| Atomic transfer | lean/Transfer.lean |
| Multi-account settlement | coq/Settlement.v |
| Concurrent composition | coq/LedgerConservation.v |

## Constructive carriers and dependent types

Monetary quantities in the Lean developments are elements of a carrier type equipped with:

- a decidable equality,
- a constructive field structure,
- a positivity predicate when required by a domain (logarithms, discount factors).

Propositions are inhabitants of dependent types. A conservation statement is not an assertion about an external state; it is a term whose type is the proposition \(\forall B,\ V(\mathrm{transfer}\ B) = V(B)\). The existence of the term is the machine-checked proof.

## Serialization and structured records

Binary and structured records in K and C# provide an executable carrier for the same algebraic identities. The K modules encode monetary quantities as pairs of integers; the C# twin in devflow-finance-twin-csharp supplies a parallel implementation whose results are cross-checked against the Coq and Lean developments on finite test vectors.

| Serialization path | Location |
|---|---|
| Array-oriented binary | k/binary.k |
| Structured records | C# twin |
| Prolog relations | prolog/ |
| SMT constraints | smt/ |

## Constraint and logic layer

SMT-LIB encodings express the same conservation and no-arbitrage identities as satisfiability problems. A model of the SMT formula is a concrete assignment of rational (or integer) values satisfying the algebraic relations. The Prolog layer encodes the double-entry and settlement relations as definite clauses; a successful query yields a witness of a balanced journal.

## License

GNU Affero General Public License, Version 3.

Documentation extent: extended mathematical reference. Mathematical illustrations are explanatory derivations. No remote modifications have been made.

```
  Debit          Credit
  ------         ------
  Account A      Account B
  -x             +x
  ----------------
  Aggregate: 0
```

```
  Rational pair
  (a, b)  with b ≠ 0
  normalize by gcd
  field operations close
```

The constructions above are independent of any particular floating-point representation. All identities remain valid under the substitution of any ordered field for \(\mathbb{Q}\). The machine-checked developments instantiate the field with rationals and, where required by Lean’s classical real numbers, with the reals.
