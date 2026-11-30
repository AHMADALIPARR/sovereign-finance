-- BlackScholes.lean — Black-Scholes pricing assumptions and the one-period
-- binomial model, in core Lean only (no Mathlib).
-- SPDX-License-Identifier: AGPL-3.0-only
-- Copyright (C) 2026 AHMADALIPARR
--
-- SCOPE. The Black-Scholes ASSUMPTIONS are stated explicitly below as a
-- structure (not theorems): a risk-free rate, a drift, a volatility, and
-- an initial price, all as scaled integers. The continuous model these
-- assumptions describe — geometric Brownian motion `dS = μS dt + σS dW`
-- — is OPEN (needs Brownian motion, the continuous Ito integral, and
-- real analysis with `Real.exp` / `Real.log`); the Black-Scholes PDE and
-- the closed-form price are therefore NOT presented as proved here.
-- What IS constructed and proved, exactly in integers, is the one-period
-- binomial model: no-arbitrage is equivalent to the risk-neutral
-- probability lying strictly between 0 and 1, the replicating
-- portfolio's cost equals the risk-neutral price (cross-multiplied, no
-- division anywhere), and the risk-neutral price is nonnegative for
-- nonnegative payoffs. All prices are numerator/denominator pairs, so
-- no division is ever performed.

-- ============================================================
-- §1. The Black-Scholes assumptions (ASSUMPTIONS, not theorems)
-- ============================================================

/-- The Black-Scholes market assumptions. ASSUMPTION: every field is
    assumed, nothing here is proved. All quantities are scaled integers
    (the user fixes one common scale, e.g. basis points times a power
    of ten): `r` is the risk-free rate per period, `mu` the drift of
    the stock, `sigma` its volatility, `s0` the initial price. The
    binomial model of §2 is the one-period version of this market: its
    up/down factors `u`, `d` are chosen (by the modeller, outside this
    file) to match `mu` and `sigma` over the period. -/
structure BlackScholesAssumptions where
  r : Int
  mu : Int
  sigma : Int
  s0 : Int
  sigma_pos : 0 < sigma
  s0_pos : 0 < s0

-- ============================================================
-- §2. One-period binomial model: no-arbitrage
-- ============================================================

/-- Risk-neutral probability, numerator: `q_num = (1 + r) - d`. The
    probability itself is `q_num / q_den`; the pair is carried instead
    of ever dividing. -/
def qNum (d r : Int) : Int := (1 + r) - d

/-- Risk-neutral probability, denominator: `q_den = u - d`. -/
def qDen (u d : Int) : Int := u - d

/-- No-arbitrage in the one-period model is exactly the statement that
    the risk-neutral probability lies strictly between 0 and 1:
    `0 < q_num < q_den` holds if and only if `d < 1 + r < u`.
    (The two directions are proved separately by `omega` so that no
    `Iff` is handed to `omega` — `omega`'s proof of an `Iff` would pull
    in `Classical.choice`.) -/
theorem noArb_iff_q (u d r : Int) :
    (0 < qNum d r ∧ qNum d r < qDen u d) ↔ (d < 1 + r ∧ 1 + r < u) := by
  unfold qNum qDen
  constructor
  · intro h
    exact ⟨by omega, by omega⟩
  · intro h
    exact ⟨by omega, by omega⟩

-- ============================================================
-- §3. Replication and the risk-neutral price
-- ============================================================

/-- The replication identity: the cost of the replicating portfolio,
    scaled by the gross risk-free return and the spread, equals the
    risk-neutral numerator. Concretely, holding `Δ` shares with
    `Δ·S0 = (Cu - Cd) / (u - d)` and cash
    `B = (u·Cd - d·Cu) / ((u - d)·(1 + r))` replicates the payoffs
    `Cu` / `Cd`; the identity below is the cross-multiplied statement
    that this portfolio's cost equals the risk-neutral price. -/
theorem replication_identity (u d r Cu Cd : Int) :
    (Cu - Cd) * (1 + r) + (u * Cd - d * Cu)
      = ((1 + r) - d) * Cu + (u - (1 + r)) * Cd := by
  simp only [Int.mul_add, Int.add_mul, Int.mul_sub, Int.sub_mul,
    Int.mul_one, Int.one_mul, Int.mul_comm]
  omega

/-- Risk-neutral price, numerator: `q_num·Cu + (q_den - q_num)·Cd`. -/
def priceNum (u d r Cu Cd : Int) : Int :=
  qNum d r * Cu + (qDen u d - qNum d r) * Cd

/-- Risk-neutral price, denominator: `q_den·(1 + r)`. The price itself
    is `priceNum / priceDen`. -/
def priceDen (u d r : Int) : Int :=
  qDen u d * (1 + r)

/-- The replication identity in price-pair form: the replicating
    portfolio's cost, cross-multiplied, is the risk-neutral numerator. -/
theorem riskNeutral_price_eq (u d r Cu Cd : Int) :
    (Cu - Cd) * (1 + r) + (u * Cd - d * Cu) = priceNum u d r Cu Cd := by
  have h : (u - d) - ((1 + r) - d) = u - (1 + r) := by omega
  unfold priceNum qNum qDen
  rw [h]
  exact replication_identity u d r Cu Cd

/-- Under no-arbitrage (and `0 ≤ d`, so the gross risk-free return is
    positive), the price denominator is positive, so the price pair
    `(priceNum, priceDen)` is a genuine positive fraction. -/
theorem priceDen_pos (u d r : Int) (h0 : 0 ≤ d)
    (h : d < 1 + r ∧ 1 + r < u) :
    0 < priceDen u d r := by
  unfold priceDen qDen
  exact Int.mul_pos (by omega) (by omega)

/-- Under no-arbitrage, the risk-neutral price of a nonnegative payoff
    is nonnegative. -/
theorem priceNum_nonneg (u d r Cu Cd : Int)
    (h : 0 < qNum d r ∧ qNum d r < qDen u d)
    (hCu : 0 ≤ Cu) (hCd : 0 ≤ Cd) :
    0 ≤ priceNum u d r Cu Cd := by
  unfold priceNum
  have h1 : 0 ≤ qNum d r * Cu := Int.mul_nonneg (by omega) hCu
  have h2 : 0 ≤ (qDen u d - qNum d r) * Cd :=
    Int.mul_nonneg (by omega) hCd
  omega

-- ============================================================
-- §4. OPEN: the continuous Black-Scholes model
-- ============================================================

-- OPEN (dep 6, continuous case). The geometric Brownian motion
-- `dS = μS dt + σS dW`, the Black-Scholes PDE, and the closed-form
-- price `C = S·N(d1) - K·e^(-rT)·N(d2)` all need Brownian motion, the
-- continuous Ito integral and Ito formula (deps 4–5, themselves OPEN in
-- the continuous case), and real analysis with `Real.exp`, `Real.log`,
-- and the normal distribution function. None of that is available in
-- this clone (no lakefile, no Mathlib dependency, core Lean only). The
-- assumptions above are stated, not proved; the one-period binomial
-- model is the complete construction achievable here.

#print axioms noArb_iff_q
#print axioms replication_identity
#print axioms riskNeutral_price_eq
#print axioms priceDen_pos
#print axioms priceNum_nonneg
