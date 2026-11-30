-- ConvexPortfolio.lean — convex portfolio admissibility on a finite space,
-- in core Lean only (no Mathlib).
-- SPDX-License-Identifier: AGPL-3.0-only
-- Copyright (C) 2026 AHMADALIPARR
--
-- SCOPE (finite case, exact). A portfolio is integer weights over `Fin n`
-- with a positive common denominator: `num : Fin n → Int`, `den : Nat`,
-- `den_pos : 0 < den`, so the actual weights are `num ω / den`. Convex
-- combinations are taken in the division-free integer form: for
-- `0 ≤ a ≤ b`, `0 < b`, `comb P Q a b` has weights
-- `a·(P.num·Q.den) + (b-a)·(Q.num·P.den)` over `b·P.den·Q.den`, i.e. the
-- weights `a/b` and `(b-a)/b` after clearing denominators. PROVED below:
-- the budget set `{P | ∑ P.num = W·P.den}` is convex, the nonnegativity
-- set `{P | ∀ ω, 0 ≤ P.num ω}` is convex, convexity is closed under
-- intersection, and a self-financing holdings process satisfies
-- `V t = V 0 + gains t` (telescoping). The continuous theory (admissible
-- strategies in continuous time, no-arbitrage / NFLVR, the fundamental
-- theorem of asset pricing) is OPEN: it needs Mathlib MeasureTheory /
-- Probability, stochastic integration in continuous time, and real
-- analysis, none of which this clone has (no lakefile, no Mathlib).

-- ============================================================
-- §0. Finite sums over `Fin n`
-- ============================================================

/-- Sum of an integer-valued function over all scenarios. -/
def finSum {n : Nat} (f : Fin n → Int) : Int := (List.map f (List.finRange n)).sum

theorem sum_map_add {α : Type} {l : List α} (f g : α → Int) :
    (l.map (fun a => f a + g a)).sum = (l.map f).sum + (l.map g).sum := by
  induction l with
  | nil => rfl
  | cons y ys ih => simp only [List.map_cons, List.sum_cons]; rw [ih]; omega

theorem sum_map_mul_left {α : Type} {l : List α} (f : α → Int) (c : Int) :
    (l.map (fun a => c * f a)).sum = c * (l.map f).sum := by
  induction l with
  | nil => simp
  | cons y ys ih => simp only [List.map_cons, List.sum_cons]; rw [ih, Int.mul_add]

theorem sum_map_mul_right {α : Type} {l : List α} (f : α → Int) (c : Int) :
    (l.map (fun a => f a * c)).sum = (l.map f).sum * c := by
  induction l with
  | nil => simp
  | cons y ys ih => simp only [List.map_cons, List.sum_cons]; rw [ih, Int.add_mul]

theorem sum_map_nonneg {α : Type} {l : List α} {f : α → Int}
    (h : ∀ a ∈ l, 0 ≤ f a) : 0 ≤ (l.map f).sum := by
  induction l with
  | nil => simp
  | cons y ys ih =>
    simp only [List.map_cons, List.sum_cons]
    have h1 := h y (by simp)
    have h2 := ih (fun a ha => h a (by simp [ha]))
    omega

theorem finSum_add {n : Nat} (f g : Fin n → Int) :
    finSum (fun ω => f ω + g ω) = finSum f + finSum g :=
  sum_map_add (l := List.finRange n) f g

theorem finSum_mul_left {n : Nat} (f : Fin n → Int) (c : Int) :
    finSum (fun ω => c * f ω) = c * finSum f :=
  sum_map_mul_left (l := List.finRange n) f c

theorem finSum_mul_right {n : Nat} (f : Fin n → Int) (c : Int) :
    finSum (fun ω => f ω * c) = finSum f * c :=
  sum_map_mul_right (l := List.finRange n) f c

theorem finSum_nonneg {n : Nat} {f : Fin n → Int} (h : ∀ ω, 0 ≤ f ω) :
    0 ≤ finSum f :=
  sum_map_nonneg (l := List.finRange n) (fun a _ => h a)

-- ============================================================
-- §1. Portfolios, convex combinations, convex sets
-- ============================================================

/-- Pure algebra behind every convexity step below: the weights `a` and
    `b - a` add up to `b`. (No hypothesis is needed: this is an identity
    in `Int`; the constraint `a ≤ b` matters only for reading the weights
    as nonnegative, which lives in the convex-set definition.) -/
theorem convex_comb_eq {X : Int} {a b : Nat} :
    (a : Int) * X + ((b : Int) - (a : Int)) * X = (b : Int) * X := by
  rw [← Int.add_mul]
  congr 1
  omega

/-- The budget identity for a convex combination: combining a portfolio
    worth `W·p` per unit with one worth `W·q` per unit, at weights `a`
    and `b - a` over the common scale `b`, is worth `W` per unit at the
    combined scale. -/
theorem weighted_budget {W : Int} {a b : Nat} {p q : Int} :
    (a : Int) * ((W * p) * q) + ((b : Int) - (a : Int)) * ((W * q) * p)
      = W * ((b : Int) * p * q) := by
  have e1 : (W * q) * p = (W * p) * q := by ac_rfl
  rw [e1, convex_comb_eq]
  ac_rfl

/-- A portfolio: integer weights `num` over a positive common denominator
    `den`. The actual weights are `num ω / den`. -/
structure Portfolio (n : Nat) where
  num : Fin n → Int
  den : Nat
  den_pos : 0 < den

/-- Convex combination of portfolios, in division-free form: rescale both
    to the common denominator `P.den * Q.den`, then take the weights
    `a / b` and `(b - a) / b` (cleared: numerator `a·… + (b-a)·…`,
    denominator `b·P.den·Q.den`). -/
def Portfolio.comb {n : Nat} (P Q : Portfolio n) (a b : Nat) (_hab : a ≤ b)
    (hb : 0 < b) : Portfolio n where
  num := fun ω => (a : Int) * (P.num ω * (Q.den : Int))
    + ((b : Int) - (a : Int)) * (Q.num ω * (P.den : Int))
  den := b * P.den * Q.den
  den_pos := Nat.mul_pos (Nat.mul_pos hb P.den_pos) Q.den_pos

/-- A set of portfolios is convex if it is closed under `Portfolio.comb`. -/
def ConvexPortfolioSet {n : Nat} (S : Portfolio n → Prop) : Prop :=
  ∀ P Q, S P → S Q → ∀ (a b : Nat) (hab : a ≤ b) (hb : 0 < b),
    S (Portfolio.comb P Q a b hab hb)

/-- Convexity is closed under intersection. -/
theorem convex_inter {n : Nat} {S T : Portfolio n → Prop}
    (hS : ConvexPortfolioSet S) (hT : ConvexPortfolioSet T) :
    ConvexPortfolioSet (fun P => S P ∧ T P) := by
  intro P Q hP hQ a b hab hb
  exact ⟨hS P Q hP.1 hQ.1 a b hab hb, hT P Q hP.2 hQ.2 a b hab hb⟩

/-- The budget set: portfolios whose total weight is `W` per unit of
    denominator. -/
def budgetSet {n : Nat} (W : Int) : Portfolio n → Prop :=
  fun P => finSum P.num = W * (P.den : Int)

/-- The budget set is convex. -/
theorem budgetSet_convex {n : Nat} (W : Int) : ConvexPortfolioSet (@budgetSet n W) := by
  intro P Q hP hQ a b _hab _hb
  have hP' : finSum P.num = W * (P.den : Int) := hP
  have hQ' : finSum Q.num = W * (Q.den : Int) := hQ
  have hcast : ((b * P.den * Q.den : Nat) : Int)
      = (b : Int) * (P.den : Int) * (Q.den : Int) := by
    rw [Int.ofNat_mul, Int.ofNat_mul]
  show finSum (fun ω => (a : Int) * (P.num ω * (Q.den : Int))
        + ((b : Int) - (a : Int)) * (Q.num ω * (P.den : Int)))
      = W * ((b * P.den * Q.den : Nat) : Int)
  rw [finSum_add, finSum_mul_left, finSum_mul_left,
    finSum_mul_right, finSum_mul_right, hP', hQ', hcast]
  exact weighted_budget

/-- The nonnegativity set: portfolios with no negative weight. -/
def nonnegSet {n : Nat} : Portfolio n → Prop :=
  fun P => ∀ ω, 0 ≤ P.num ω

/-- The nonnegativity set is convex. -/
theorem nonnegSet_convex {n : Nat} : ConvexPortfolioSet (@nonnegSet n) := by
  intro P Q hP hQ a b hab _hb ω
  show 0 ≤ (a : Int) * (P.num ω * (Q.den : Int))
      + ((b : Int) - (a : Int)) * (Q.num ω * (P.den : Int))
  have h1 : 0 ≤ (a : Int) * (P.num ω * (Q.den : Int)) :=
    Int.mul_nonneg (by omega) (Int.mul_nonneg (hP ω) (by omega))
  have h2 : 0 ≤ ((b : Int) - (a : Int)) * (Q.num ω * (P.den : Int)) :=
    Int.mul_nonneg (by omega) (Int.mul_nonneg (hQ ω) (by omega))
  omega

-- ============================================================
-- §2. Self-financing holdings and the value process
-- ============================================================

/-- Value of holdings `H` at prices `S` at time `t`: the total
    holdings-times-prices over all scenarios (integer units; a common
    denominator, if any, is a constant factor). -/
def value {n : Nat} (H S : Nat → Fin n → Int) (t : Nat) : Int :=
  finSum (fun ω => H t ω * S t ω)

/-- Cumulative gains from holding `H` while prices move: at each step the
    holdings `H t` earn the price change `S (t+1) - S t`. -/
def gains {n : Nat} (H S : Nat → Fin n → Int) : Nat → Int
  | 0 => 0
  | t + 1 => gains H S t + finSum (fun ω => H t ω * (S (t + 1) ω - S t ω))

/-- Self-financing: no cash is added or withdrawn, so the change in value
    over one period is exactly the gains on the holdings. -/
def SelfFinancing {n : Nat} (H S : Nat → Fin n → Int) : Prop :=
  ∀ t, value H S (t + 1) - value H S t
    = finSum (fun ω => H t ω * (S (t + 1) ω - S t ω))

/-- Telescoping: a self-financing value process is its initial value plus
    cumulative gains. Proved by induction on `t`. -/
theorem value_eq_gains {n : Nat} {H S : Nat → Fin n → Int}
    (sf : SelfFinancing H S) (t : Nat) :
    value H S t = value H S 0 + gains H S t := by
  induction t with
  | zero => simp [gains]
  | succ t ih =>
    have hsf := sf t
    rw [show gains H S (t + 1)
        = gains H S t + finSum (fun ω => H t ω * (S (t + 1) ω - S t ω)) from rfl]
    omega

/-- Admissibility: a holdings process is admissible for the convex
    constraint set `C` when it is self-financing and its holdings at
    every time lie in `C` (read as the portfolio with denominator `1`). -/
def Admissible {n : Nat} (C : Portfolio n → Prop) (H S : Nat → Fin n → Int) :
    Prop :=
  SelfFinancing H S ∧ ∀ t, C ⟨H t, 1, by omega⟩

-- ============================================================
-- §3. OPEN: the continuous theory
-- ============================================================

-- OPEN (dep 7, continuous case). Admissible strategies in continuous
-- time, the no-arbitrage / NFLVR condition, and the fundamental theorem
-- of asset pricing all need the continuous stochastic integral (Ito,
-- dep 4, itself OPEN in the continuous case), Mathlib MeasureTheory /
-- Probability, and real analysis. None of that is available in this
-- clone (no lakefile, no Mathlib dependency, core Lean only). The finite
-- integer case above — convex constraint sets, self-financing, and the
-- telescoping value identity — is the complete construction achievable
-- here.

#print axioms convex_comb_eq
#print axioms weighted_budget
#print axioms convex_inter
#print axioms budgetSet_convex
#print axioms nonnegSet_convex
#print axioms value_eq_gains
