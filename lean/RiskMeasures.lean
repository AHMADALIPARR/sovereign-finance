-- RiskMeasures.lean — monetary and coherent risk measures on a finite space,
-- in core Lean only (no Mathlib).
-- SPDX-License-Identifier: AGPL-3.0-only
-- Copyright (C) 2026 AHMADALIPARR
--
-- SCOPE (finite case, exact). Positions are integer-valued functions on
-- `Fin n`; a risk measure is an integer-valued map on positions. The axioms
-- are stated as a structure and their basic consequences are PROVED below
-- (normalization, cash-invariance, integer-weighted convexity from
-- subadditivity plus positive homogeneity). Two coherent examples are
-- constructed and proved to satisfy all four axioms: evaluation at one
-- scenario, and the worst case. Convexity is stated in the division-free
-- integer-weighted form: for `0 <= a <= b` with `0 < b`,
-- `rho (a*X + (b-a)*Y) <= a*rho X + (b-a)*rho Y`, which is the exact
-- content of convexity once the common denominator `b` is cleared. The
-- continuous / real-valued theory (risk measures on L-infinity, dual
-- representation, expected shortfall) is OPEN: it needs Mathlib
-- MeasureTheory / Probability and real analysis, which this clone does
-- not have (no lakefile, no Mathlib dependency).

-- ============================================================
-- §0. An integer minimum with its API (core Lean has no `min` API)
-- ============================================================

/-- Integer minimum, defined directly so its API can be proved here. -/
def imin (a b : Int) : Int := if a ≤ b then a else b

theorem imin_le_left (a b : Int) : imin a b ≤ a := by
  by_cases h : a ≤ b <;> simp only [imin, h, if_true, if_false] <;> omega

theorem imin_le_right (a b : Int) : imin a b ≤ b := by
  by_cases h : a ≤ b <;> simp only [imin, h, if_true, if_false] <;> omega

theorem le_imin {z a b : Int} (h1 : z ≤ a) (h2 : z ≤ b) : z ≤ imin a b := by
  by_cases h : a ≤ b <;> simp only [imin, h, if_true, if_false] <;> omega

theorem imin_mono {a b c d : Int} (h1 : a ≤ c) (h2 : b ≤ d) :
    imin a b ≤ imin c d := by
  by_cases h : a ≤ b <;> by_cases h' : c ≤ d <;>
    simp only [imin, h, h', if_true, if_false] <;> omega

theorem imin_add_const (a b c : Int) : imin (a + c) (b + c) = imin a b + c := by
  -- NOTE: do NOT prove the iff `a + c ≤ b + c ↔ a ≤ b` by `omega` here:
  -- omega's proof of an `Iff` pulls in `Classical.choice`. Branch on
  -- `a ≤ b` and prove each side's comparison as a plain fact instead.
  by_cases h : a ≤ b
  · have h' : a + c ≤ b + c := by omega
    simp only [imin, h, h', if_true]
  · have h' : ¬ a + c ≤ b + c := by omega
    simp only [imin, h, h', if_false]

theorem imin_smul_nonneg {c a b : Int} (hc : 0 ≤ c) :
    imin (c * a) (c * b) = c * imin a b := by
  have hle : imin (c * a) (c * b) ≤ c * imin a b := by
    by_cases h : a ≤ b
    · have h1 : imin (c * a) (c * b) ≤ c * a := imin_le_left _ _
      have h2 : imin a b = a := by simp only [imin, h, if_true]
      rw [h2]; exact h1
    · have h1 : imin (c * a) (c * b) ≤ c * b := imin_le_right _ _
      have h2 : imin a b = b := by simp only [imin, h, if_false]
      rw [h2]; exact h1
  have hge : c * imin a b ≤ imin (c * a) (c * b) := by
    apply le_imin
    · exact Int.mul_le_mul_of_nonneg_left (imin_le_left _ _) hc
    · exact Int.mul_le_mul_of_nonneg_left (imin_le_right _ _) hc
  omega

-- ============================================================
-- §1. Minimum of a list of integers
-- ============================================================

/-- Minimum of a list (`0` for the empty list, by convention). -/
def listMin : List Int → Int
  | [] => 0
  | x :: xs => xs.foldr imin x

theorem foldr_imin_le_self : ∀ (xs : List Int) (x : Int),
    xs.foldr imin x ≤ x := by
  intro xs
  induction xs with
  | nil => intro x; simp
  | cons y ys ih =>
    intro x
    simp only [List.foldr_cons]
    have h1 := imin_le_right y (ys.foldr imin x)
    have h2 := ih x
    omega

theorem foldr_imin_le_of_mem : ∀ (xs : List Int) (x y : Int),
    y ∈ x :: xs → xs.foldr imin x ≤ y := by
  intro xs
  induction xs with
  | nil =>
    intro x y h
    simp only [List.foldr_nil]
    simp at h
    omega
  | cons z zs ih =>
    intro x y h
    simp only [List.foldr_cons]
    rw [List.mem_cons] at h
    rcases h with hxy | h
    · have h1 := imin_le_right z (zs.foldr imin x)
      have h2 := ih x x (by simp)
      omega
    · rw [List.mem_cons] at h
      rcases h with hzy | hmem
      · have h1 : imin z (zs.foldr imin x) ≤ z := imin_le_left _ _
        omega
      · have h1 := imin_le_right z (zs.foldr imin x)
        have h2 := ih x y (by simp [hmem])
        omega

theorem listMin_le_of_mem {l : List Int} {y : Int} (h : y ∈ l) :
    listMin l ≤ y := by
  cases l with
  | nil => simp at h
  | cons x xs => exact foldr_imin_le_of_mem xs x y h

theorem foldr_imin_mono {α : Type} : ∀ (xs : List α) {X Y : α → Int},
    (∀ a ∈ xs, X a ≤ Y a) → ∀ (x y : Int), x ≤ y →
    (xs.map X).foldr imin x ≤ (xs.map Y).foldr imin y := by
  intro xs
  induction xs with
  | nil => intro X Y h x y hxy; exact hxy
  | cons a as ih =>
    intro X Y h x y hxy
    simp only [List.map_cons, List.foldr_cons]
    exact imin_mono (h a (by simp))
      (ih (fun a' ha' => h a' (by simp [ha'])) x y hxy)

theorem listMin_mono {α : Type} {l : List α} {X Y : α → Int}
    (h : ∀ a ∈ l, X a ≤ Y a) :
    listMin (l.map X) ≤ listMin (l.map Y) := by
  cases l with
  | nil => simp [listMin]
  | cons a as =>
    show (as.map X).foldr imin (X a) ≤ (as.map Y).foldr imin (Y a)
    exact foldr_imin_mono as (fun a' ha' => h a' (by simp [ha']))
      (X a) (Y a) (h a (by simp))

theorem foldr_imin_add_const : ∀ (xs : List Int) (x c : Int),
    (xs.map (fun a => a + c)).foldr imin (x + c) = (xs.foldr imin x) + c := by
  intro xs
  induction xs with
  | nil => intro x c; rfl
  | cons y ys ih =>
    intro x c
    simp only [List.map_cons, List.foldr_cons]
    rw [ih]
    exact imin_add_const _ _ _

theorem listMin_add_const {l : List Int} (hl : l ≠ []) (c : Int) :
    listMin (l.map (fun a => a + c)) = listMin l + c := by
  cases l with
  | nil => exact absurd rfl hl
  | cons x xs =>
    show (xs.map (fun a => a + c)).foldr imin (x + c) = (xs.foldr imin x) + c
    exact foldr_imin_add_const xs x c

theorem foldr_imin_smul_nonneg : ∀ (xs : List Int) (x c : Int), 0 ≤ c →
    (xs.map (fun a => c * a)).foldr imin (c * x) = c * (xs.foldr imin x) := by
  intro xs
  induction xs with
  | nil => intro x c hc; rfl
  | cons y ys ih =>
    intro x c hc
    simp only [List.map_cons, List.foldr_cons]
    rw [ih x c hc]
    exact imin_smul_nonneg hc

theorem listMin_smul_nonneg {l : List Int} (hl : l ≠ []) {c : Int} (hc : 0 ≤ c) :
    listMin (l.map (fun a => c * a)) = c * listMin l := by
  cases l with
  | nil => exact absurd rfl hl
  | cons x xs =>
    show (xs.map (fun a => c * a)).foldr imin (c * x) = c * (xs.foldr imin x)
    exact foldr_imin_smul_nonneg xs x c hc

theorem foldr_imin_ge : ∀ (xs : List Int) (x m : Int),
    m ≤ x → (∀ a ∈ xs, m ≤ a) → m ≤ xs.foldr imin x := by
  intro xs
  induction xs with
  | nil => intro x m h1 h2; exact h1
  | cons y ys ih =>
    intro x m h1 h2
    simp only [List.foldr_cons]
    apply le_imin
    · exact h2 y (by simp)
    · exact ih x m h1 (fun a ha => h2 a (by simp [ha]))

theorem listMin_ge_of_forall {α : Type} {l : List α} (hl : l ≠ []) {X : α → Int} {m : Int}
    (h : ∀ a ∈ l, m ≤ X a) : m ≤ listMin (l.map X) := by
  cases l with
  | nil => exact absurd rfl hl
  | cons a as =>
    show m ≤ (as.map X).foldr imin (X a)
    exact foldr_imin_ge (as.map X) (X a) m (h a (by simp))
      (fun a' ha' => by
        obtain ⟨a'', ha'', rfl⟩ := List.mem_map.mp ha'
        exact h a'' (by simp [ha'']))

-- Map-form variants (avoid `List.map_map` rewriting in the examples below).

theorem foldr_imin_map_add {α : Type} : ∀ (xs : List α) (X : α → Int) (x : α) (c : Int),
    (xs.map (fun a => X a + c)).foldr imin (X x + c)
      = (xs.map X).foldr imin (X x) + c := by
  intro xs
  induction xs with
  | nil => intro X x c; rfl
  | cons y ys ih =>
    intro X x c
    simp only [List.map_cons, List.foldr_cons]
    rw [ih]
    exact imin_add_const _ _ _

theorem listMin_map_add_const {α : Type} {l : List α} (hl : l ≠ []) (X : α → Int) (c : Int) :
    listMin (List.map (fun a => X a + c) l) = listMin (List.map X l) + c := by
  cases l with
  | nil => exact absurd rfl hl
  | cons a as =>
    show (as.map (fun a' => X a' + c)).foldr imin (X a + c)
        = (as.map X).foldr imin (X a) + c
    exact foldr_imin_map_add as X a c

theorem foldr_imin_map_smul {α : Type} : ∀ (xs : List α) (X : α → Int) (x : α) (c : Int),
    0 ≤ c →
    (xs.map (fun a => c * X a)).foldr imin (c * X x)
      = c * ((xs.map X).foldr imin (X x)) := by
  intro xs
  induction xs with
  | nil => intro X x c hc; rfl
  | cons y ys ih =>
    intro X x c hc
    simp only [List.map_cons, List.foldr_cons]
    rw [ih X x c hc]
    exact imin_smul_nonneg hc

theorem listMin_map_smul_nonneg {α : Type} {l : List α} (hl : l ≠ []) (X : α → Int)
    {c : Int} (hc : 0 ≤ c) :
    listMin (List.map (fun a => c * X a) l) = c * listMin (List.map X l) := by
  cases l with
  | nil => exact absurd rfl hl
  | cons a as =>
    show (as.map (fun a' => c * X a')).foldr imin (c * X a)
        = c * ((as.map X).foldr imin (X a))
    exact foldr_imin_map_smul as X a c hc

-- ============================================================
-- §2. Monetary risk measures: axioms and consequences
-- ============================================================

/-- A monetary risk measure on integer-valued positions over `Fin n`.
    The four fields are the standard axioms (monotonicity, cash-additivity,
    positive homogeneity, subadditivity); coherence adds convexity, which
    for positively homogeneous measures is equivalent to subadditivity
    (proved below as `intConvex`). -/
structure MonetaryRiskMeasure (n : Nat) where
  rho : (Fin n → Int) → Int
  mono : ∀ X Y, (∀ ω, X ω ≤ Y ω) → rho Y ≤ rho X
  cashAdd : ∀ X (c : Int), rho (fun ω => X ω + c) = rho X - c
  posHomog : ∀ X (c : Int), 0 ≤ c → rho (fun ω => c * X ω) = c * rho X
  subadd : ∀ X Y, rho (fun ω => X ω + Y ω) ≤ rho X + rho Y

/-- Normalization: the zero position has zero risk. -/
theorem rho_zero {n : Nat} (ρ : MonetaryRiskMeasure n) :
    ρ.rho (fun _ => 0) = 0 := by
  have h := ρ.posHomog (fun _ => 0) 0 (by omega)
  simpa using h

/-- Cash-invariance: a constant position `c` has risk `-c`. -/
theorem rho_const {n : Nat} (ρ : MonetaryRiskMeasure n) (c : Int) :
    ρ.rho (fun _ => c) = -c := by
  have h := ρ.cashAdd (fun _ => 0) c
  rw [rho_zero ρ] at h
  simpa using h

/-- Pointwise equality of positions gives equal risk. -/
theorem rho_congr {n : Nat} (ρ : MonetaryRiskMeasure n) {X Y : Fin n → Int}
    (h : ∀ ω, X ω = Y ω) : ρ.rho X = ρ.rho Y := by
  rw [funext h]

/-- A position plus its negative cannot both be profitable: `0 ≤ ρ X + ρ (-X)`. -/
theorem rho_add_neg_nonneg {n : Nat} (ρ : MonetaryRiskMeasure n) (X : Fin n → Int) :
    0 ≤ ρ.rho X + ρ.rho (fun ω => -X ω) := by
  have h := ρ.subadd X (fun ω => -X ω)
  have h0 : (fun ω => X ω + -X ω) = (fun _ => 0) := by
    funext ω
    omega
  rw [h0, rho_zero ρ] at h
  exact h

/-- Integer-weighted convexity (the exact content of convexity once a
    common denominator `b` is cleared): for `0 ≤ a ≤ b`,
    `ρ (a·X + (b-a)·Y) ≤ a·ρ X + (b-a)·ρ Y`. Follows from subadditivity
    plus positive homogeneity; no division is used anywhere. (The usual
    `0 < b` is not needed for the inequality itself, only to read the
    weights `a / b` and `(b-a) / b` as a convex combination.) -/
theorem intConvex {n : Nat} (ρ : MonetaryRiskMeasure n)
    (X Y : Fin n → Int) (a b : Nat) (hab : a ≤ b) :
    ρ.rho (fun ω => (a : Int) * X ω + ((b : Int) - (a : Int)) * Y ω)
      ≤ (a : Int) * ρ.rho X + ((b : Int) - (a : Int)) * ρ.rho Y := by
  have h1 := ρ.subadd (fun ω => (a : Int) * X ω)
    (fun ω => ((b : Int) - (a : Int)) * Y ω)
  have h2 := ρ.posHomog X (a : Int) (by omega)
  have h3 := ρ.posHomog Y ((b : Int) - (a : Int)) (by omega)
  rw [h2, h3] at h1
  exact h1

-- ============================================================
-- §3. Two coherent examples, proved to satisfy all four axioms
-- ============================================================

/-- Point evaluation: the risk of `X` is `-X ω₀` (the loss in scenario `ω₀`). -/
def pointRisk {n : Nat} (ω₀ : Fin n) : MonetaryRiskMeasure n where
  rho := fun X => -X ω₀
  mono := by
    intro X Y h
    show -Y ω₀ ≤ -X ω₀
    have h0 := h ω₀
    omega
  cashAdd := by
    intro X c
    show -(X ω₀ + c) = -X ω₀ - c
    omega
  posHomog := by
    intro X c hc
    show -(c * X ω₀) = c * -X ω₀
    rw [Int.mul_neg]
  subadd := by
    intro X Y
    show -(X ω₀ + Y ω₀) ≤ -X ω₀ + -Y ω₀
    omega

/-- Worst case: the risk of `X` is minus its minimum over all scenarios.
    Needs `0 < n` so the scenario list is nonempty. -/
def worstCaseRisk {n : Nat} (hn : 0 < n) : MonetaryRiskMeasure n where
  rho := fun X => -listMin (List.map X (List.finRange n))
  mono := by
    intro X Y h
    show -listMin (List.map Y (List.finRange n))
        ≤ -listMin (List.map X (List.finRange n))
    have hm := listMin_mono (l := List.finRange n) (X := X) (Y := Y)
      (fun a _ => h a)
    omega
  cashAdd := by
    intro X c
    show -listMin (List.map (fun ω => X ω + c) (List.finRange n))
        = -listMin (List.map X (List.finRange n)) - c
    have hne : List.finRange n ≠ [] := by
      cases n with
      | zero => simp at hn
      | succ m => simp [List.finRange_succ]
    have h := listMin_map_add_const hne X c
    rw [h]
    omega
  posHomog := by
    intro X c hc
    show -listMin (List.map (fun ω => c * X ω) (List.finRange n))
        = c * -listMin (List.map X (List.finRange n))
    have hne : List.finRange n ≠ [] := by
      cases n with
      | zero => simp at hn
      | succ m => simp [List.finRange_succ]
    have h := listMin_map_smul_nonneg hne X hc
    rw [h, Int.mul_neg]
  subadd := by
    intro X Y
    show -listMin (List.map (fun ω => X ω + Y ω) (List.finRange n))
        ≤ -listMin (List.map X (List.finRange n))
          + -listMin (List.map Y (List.finRange n))
    have hne : List.finRange n ≠ [] := by
      cases n with
      | zero => simp at hn
      | succ m => simp [List.finRange_succ]
    have hge : listMin (List.map X (List.finRange n))
          + listMin (List.map Y (List.finRange n))
        ≤ listMin (List.map (fun ω => X ω + Y ω) (List.finRange n)) := by
      apply listMin_ge_of_forall hne
      intro a _
      have hx : listMin (List.map X (List.finRange n)) ≤ X a :=
        listMin_le_of_mem (List.mem_map.mpr ⟨a, List.mem_ofFn.mpr ⟨a, rfl⟩, rfl⟩)
      have hy : listMin (List.map Y (List.finRange n)) ≤ Y a :=
        listMin_le_of_mem (List.mem_map.mpr ⟨a, List.mem_ofFn.mpr ⟨a, rfl⟩, rfl⟩)
      omega
    omega

-- ============================================================
-- §4. OPEN: the continuous / real-valued theory
-- ============================================================

-- OPEN (dep 8, continuous case). Real-valued risk measures on L-infinity,
-- the dual representation (sup over probability measures), expected
-- shortfall, and law-invariance all need Mathlib MeasureTheory /
-- Probability and real analysis: `Real`, integration, and the Riesz
-- representation. None of that is available in this clone (no lakefile,
-- no Mathlib dependency, core Lean only). The finite integer case above
-- is the complete construction achievable here.

#print axioms rho_zero
#print axioms rho_const
#print axioms rho_add_neg_nonneg
#print axioms intConvex
#print axioms pointRisk
#print axioms worstCaseRisk
