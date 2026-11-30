-- Martingale.lean — finite probability, filtrations, conditional expectation,
-- and discrete martingales, in core Lean only (no Mathlib).
-- SPDX-License-Identifier: AGPL-3.0-only
-- Copyright (C) 2026 AHMADALIPARR
--
-- SCOPE (finite case, exact). The sample space is `Fin n` with natural-number
-- weights; random variables are integer-valued. Probabilities and conditional
-- expectations are carried as exact integer pairs (numerator, denominator)
-- so that no division is ever performed: `E[X | F]` on a block `B` is the
-- pair `(condNum w X B, condDen w B)`, and `E[X | F] = Y` on `B` means the
-- cross-multiplied integer identity `condNum w X B = Y * condDen w B`.
-- Every theorem below is proved from the definitions by the Lean kernel.
-- The CONTINUOUS case (general measure spaces, real-valued variables, the
-- Ito integral, the Ito formula, Black-Scholes) is OPEN: it needs Mathlib
-- MeasureTheory / Probability / real analysis, which this clone does not
-- have (no lakefile, no Mathlib dependency). See BlackScholes.lean and
-- ItoCalculus.lean for the exact blockers.
-- Every theorem below is proved from the definitions by the Lean kernel.

-- ============================================================
-- §0. List-sum helpers (core Lean has only sum_nil / sum_cons)
-- ============================================================

theorem sum_append_int (xs ys : List Int) : (xs ++ ys).sum = xs.sum + ys.sum := by
  induction xs with
  | nil => simp
  | cons a as ih => simp [List.sum_cons, ih, Int.add_assoc]

theorem sum_map_add (xs : List α) (f g : α → Int) :
    (xs.map (fun x => f x + g x)).sum = (xs.map f).sum + (xs.map g).sum := by
  induction xs with
  | nil => simp
  | cons a as ih => simp [List.map_cons, List.sum_cons, ih, Int.add_assoc, Int.add_left_comm]

theorem sum_map_congr {xs : List α} {f g : α → Int} (h : ∀ x ∈ xs, f x = g x) :
    (xs.map f).sum = (xs.map g).sum := by
  induction xs with
  | nil => simp
  | cons a as ih =>
    simp only [List.map_cons, List.sum_cons]
    rw [h a (by simp), ih (fun x hx => h x (by simp [hx]))]

theorem sum_map_mul_left (xs : List α) (c : Int) (f : α → Int) :
    (xs.map (fun x => c * f x)).sum = c * (xs.map f).sum := by
  induction xs with
  | nil => simp
  | cons a as ih => simp [List.map_cons, List.sum_cons, Int.mul_add, ih]

theorem sum_map_le {xs : List α} {f g : α → Int} (h : ∀ x ∈ xs, f x ≤ g x) :
    (xs.map f).sum ≤ (xs.map g).sum := by
  induction xs with
  | nil => simp
  | cons a as ih =>
    simp only [List.map_cons, List.sum_cons]
    have h1 := h a (by simp)
    have h2 := ih (fun x hx => h x (by simp [hx]))
    omega

theorem sum_flatten_int (Bs : List (List Int)) :
    Bs.flatten.sum = (Bs.map (fun B => B.sum)).sum := by
  induction Bs with
  | nil => simp
  | cons B Bs ih =>
    simp only [List.flatten_cons, List.map_cons, List.sum_cons, sum_append_int, ih]

/-- Sum over a flattened list of blocks, grouped by block. -/
theorem sum_map_flatten {α : Type} (Bs : List (List α)) (f : α → Int) :
    (Bs.flatten.map f).sum = (Bs.map (fun B => (B.map f).sum)).sum := by
  induction Bs with
  | nil => simp
  | cons B Bs ih =>
    simp only [List.flatten_cons, List.map_append, sum_append_int, List.map_cons,
      List.sum_cons, ih]

theorem filter_false' (xs : List α) : xs.filter (fun _ => false) = [] := by
  induction xs with
  | nil => rfl
  | cons a as ih => simp [ih]

theorem filter_true' (xs : List α) : xs.filter (fun _ => true) = xs := by
  induction xs with
  | nil => rfl
  | cons a as ih => simp [ih]

theorem filter_sum_ie (xs : List α) (w : α → Nat) (p q : α → Bool) :
    ((xs.filter p).map w).sum + ((xs.filter q).map w).sum
      = ((xs.filter (fun x => p x || q x)).map w).sum
        + ((xs.filter (fun x => p x && q x)).map w).sum := by
  induction xs with
  | nil => simp
  | cons a as ih =>
    cases hp : p a <;> cases hq : q a <;>
      simp [List.filter_cons, hp, hq, List.map_cons, List.sum_cons, ih] <;> omega

theorem filter_sum_mono {xs : List α} (w : α → Nat) {p q : α → Bool}
    (h : ∀ x ∈ xs, p x = true → q x = true) :
    ((xs.filter p).map w).sum ≤ ((xs.filter q).map w).sum := by
  induction xs with
  | nil => simp
  | cons a as ih =>
    have ih' := ih (fun x hx => h x (List.mem_cons_of_mem a hx))
    cases hp : p a <;> cases hq : q a
    · simp [List.filter_cons, hp, hq, ih']
    · simp [List.filter_cons, hp, hq, List.map_cons, List.sum_cons, ih'] <;> omega
    · have hc := h a (by simp) hp
      rw [hq] at hc
      exact Bool.noConfusion hc
    · simp [List.filter_cons, hp, hq, List.map_cons, List.sum_cons, ih'] <;> omega

-- ============================================================
-- §1. Finite probability space: weights, measure of an event
-- ============================================================

/-- Total weight of the space. -/
def totalWeight {n : Nat} (w : Fin n → Nat) : Nat :=
  ((List.finRange n).map w).sum

/-- Measure (integer weight) of an event `A`, given as a Bool predicate. -/
def finMeas {n : Nat} (w : Fin n → Nat) (A : Fin n → Bool) : Nat :=
  (((List.finRange n).filter A).map w).sum

theorem finMeas_empty {n : Nat} (w : Fin n → Nat) :
    finMeas w (fun _ => false) = 0 := by
  simp [finMeas, filter_false']

theorem finMeas_univ {n : Nat} (w : Fin n → Nat) :
    finMeas w (fun _ => true) = totalWeight w := by
  simp [finMeas, totalWeight, filter_true']

theorem finMeas_mono {n : Nat} (w : Fin n → Nat) {A B : Fin n → Bool}
    (h : ∀ ω, A ω = true → B ω = true) : finMeas w A ≤ finMeas w B :=
  filter_sum_mono w (fun ω _ => h ω)

theorem finMeas_le_total {n : Nat} (w : Fin n → Nat) (A : Fin n → Bool) :
    finMeas w A ≤ totalWeight w := by
  have h : finMeas w A ≤ finMeas w (fun _ => true) :=
    finMeas_mono w (fun ω _ => rfl)
  rwa [finMeas_univ] at h

/-- Filtering by a predicate that is nowhere true gives the empty list. -/
theorem filter_and_false (xs : List α) (p q : α → Bool)
    (h : ∀ x, (p x && q x) = false) :
    xs.filter (fun x => p x && q x) = [] := by
  induction xs with
  | nil => rfl
  | cons a as ih => simp [List.filter_cons, h a, ih]

/-- Finite additivity for disjoint events. -/
theorem finMeas_add_disjoint {n : Nat} (w : Fin n → Nat) {A B : Fin n → Bool}
    (hdisj : ∀ ω, (A ω && B ω) = false) :
    finMeas w (fun ω => A ω || B ω) = finMeas w A + finMeas w B := by
  have h := filter_sum_ie (List.finRange n) w A B
  have h1 : (((List.finRange n).filter (fun ω => A ω && B ω)).map w).sum = 0 := by
    simp [filter_and_false (List.finRange n) A B hdisj]
  simp only [finMeas]
  omega

/-- Complement rule: an event and its complement split the total weight. -/
theorem finMeas_compl {n : Nat} (w : Fin n → Nat) (A : Fin n → Bool) :
    finMeas w A + finMeas w (fun ω => !A ω) = totalWeight w := by
  have hadd := finMeas_add_disjoint w (A := A) (B := fun ω => !A ω)
    (fun ω => by cases h : A ω <;> simp [h])
  have hunion : (fun ω => A ω || !A ω) = (fun _ => true) := by
    funext ω
    cases h : A ω <;> simp [h]
  rw [hunion, finMeas_univ] at hadd
  exact hadd.symm

-- ============================================================
-- §2. Finite algebras, partitions, filtrations
-- ============================================================

/-- A finite algebra of sets on `Fin n`: a collection of Bool predicates
closed under the whole space, complement, and binary union. In the finite
case binary closure is the whole story; countable closure is the OPEN
generalisation (needs Mathlib MeasureTheory). -/
structure FinAlgebra (n : Nat) where
  mem : (Fin n → Bool) → Prop
  univ_mem : mem (fun _ => true)
  compl_mem : ∀ {A}, mem A → mem (fun ω => !A ω)
  union_mem : ∀ {A B}, mem A → mem B → mem (fun ω => A ω || B ω)

namespace FinAlgebra

theorem empty_mem {n : Nat} (𝒜 : FinAlgebra n) : 𝒜.mem (fun _ => false) :=
  𝒜.compl_mem 𝒜.univ_mem

/-- Transport of membership along an equality of predicates. -/
theorem mem_of_eq {n : Nat} (𝒜 : FinAlgebra n) {A B : Fin n → Bool}
    (h : A = B) (hm : 𝒜.mem A) : 𝒜.mem B := h ▸ hm

theorem inter_mem {n : Nat} (𝒜 : FinAlgebra n) {A B : Fin n → Bool}
    (hA : 𝒜.mem A) (hB : 𝒜.mem B) : 𝒜.mem (fun ω => A ω && B ω) := by
  have h := 𝒜.union_mem (𝒜.compl_mem hA) (𝒜.compl_mem hB)
  have h2 := 𝒜.compl_mem h
  have heq : (fun ω => !(!A ω || !B ω)) = (fun ω => A ω && B ω) := by
    funext ω
    cases hAω : A ω <;> cases hBω : B ω <;> simp [hAω, hBω]
  exact 𝒜.mem_of_eq heq h2

theorem diff_mem {n : Nat} (𝒜 : FinAlgebra n) {A B : Fin n → Bool}
    (hA : 𝒜.mem A) (hB : 𝒜.mem B) : 𝒜.mem (fun ω => A ω && !B ω) :=
  𝒜.inter_mem hA (𝒜.compl_mem hB)

end FinAlgebra

/-- A partition of the finite space: a list of blocks whose concatenation
is exactly the list of all outcomes (so every outcome lies in exactly one
block), with the disjointness stated directly. -/
structure FinPartition (n : Nat) where
  blocks : List (List (Fin n))
  covers : blocks.flatten = List.finRange n
  disjoint : ∀ B₁ ∈ blocks, ∀ B₂ ∈ blocks, ∀ ω, ω ∈ B₁ → ω ∈ B₂ → B₁ = B₂

namespace FinPartition

/-- The trivial partition: one block, the whole space. -/
def trivial (n : Nat) : FinPartition n where
  blocks := [List.finRange n]
  covers := by simp
  disjoint := by
    intro B₁ h₁ B₂ h₂ ω _ _
    simp at h₁ h₂
    rw [h₁, h₂]

/-- The discrete partition: every outcome in its own block. -/
def discrete (n : Nat) : FinPartition n where
  blocks := (List.finRange n).map (fun ω => [ω])
  covers := by
    induction (List.finRange n) with
    | nil => rfl
    | cons a as ih => simp [ih]
  disjoint := by
    intro B₁ h₁ B₂ h₂ ω hω₁ hω₂
    simp only [List.map_cons, List.mem_map, List.mem_singleton] at h₁ h₂
    obtain ⟨ω₁, hω₁', rfl⟩ := h₁
    obtain ⟨ω₂, hω₂', rfl⟩ := h₂
    simp only [List.mem_singleton] at hω₁ hω₂
    rw [← hω₁, ← hω₂]

/-- Every outcome lies in some block. -/
theorem exists_block {n : Nat} (P : FinPartition n) (ω : Fin n) :
    ∃ B ∈ P.blocks, ω ∈ B := by
  have hω : ω ∈ List.finRange n := List.mem_ofFn.mpr ⟨ω, rfl⟩
  rw [← P.covers] at hω
  exact List.mem_flatten.mp hω

end FinPartition

-- ============================================================
-- §3. Conditional expectation (finite case, exact pairs)
-- ============================================================

/-- Numerator of `E[X | block B]`: the weight-times-value sum over `B`. -/
def condNum {n : Nat} (w : Fin n → Nat) (X : Fin n → Int) (B : List (Fin n)) : Int :=
  (B.map (fun ω => (w ω : Int) * X ω)).sum

/-- Denominator of `E[X | block B]`: the weight of `B`. -/
def condDen {n : Nat} (w : Fin n → Nat) (B : List (Fin n)) : Int :=
  (B.map (fun ω => (w ω : Int))).sum

/-- `E[X | B]` as an exact pair (numerator, denominator). -/
def condPair {n : Nat} (w : Fin n → Nat) (X : Fin n → Int) (B : List (Fin n)) :
    Int × Int :=
  (condNum w X B, condDen w B)

theorem condNum_empty {n : Nat} (w : Fin n → Nat) (X : Fin n → Int) :
    condNum w X [] = 0 := by simp [condNum]

theorem condDen_empty {n : Nat} (w : Fin n → Nat) : condDen w [] = 0 := by
  simp [condDen]

/-- Linearity of the conditional-expectation numerator. -/
theorem condNum_add {n : Nat} (w : Fin n → Nat) (X Y : Fin n → Int)
    (B : List (Fin n)) :
    condNum w (fun ω => X ω + Y ω) B = condNum w X B + condNum w Y B := by
  calc (B.map (fun ω => (w ω : Int) * (X ω + Y ω))).sum
      = (B.map (fun ω => (w ω : Int) * X ω + (w ω : Int) * Y ω)).sum :=
        sum_map_congr (fun ω _ => Int.mul_add _ _ _)
    _ = condNum w X B + condNum w Y B := sum_map_add B _ _

/-- Scaling of the conditional-expectation numerator. -/
theorem condNum_smul {n : Nat} (w : Fin n → Nat) (c : Int) (X : Fin n → Int)
    (B : List (Fin n)) :
    condNum w (fun ω => c * X ω) B = c * condNum w X B := by
  calc (B.map (fun ω => (w ω : Int) * (c * X ω))).sum
      = (B.map (fun ω => c * ((w ω : Int) * X ω))).sum :=
        sum_map_congr (fun ω _ => by
          rw [← Int.mul_assoc, Int.mul_comm (w ω : Int) c, Int.mul_assoc])
    _ = c * condNum w X B := sum_map_mul_left B c _

/-- The conditional expectation of a constant is that constant (pair form). -/
theorem condNum_const {n : Nat} (w : Fin n → Nat) (c : Int) (B : List (Fin n)) :
    condNum w (fun _ => c) B = c * condDen w B := by
  calc (B.map (fun ω => (w ω : Int) * c)).sum
      = (B.map (fun ω => c * (w ω : Int))).sum :=
        sum_map_congr (fun ω _ => Int.mul_comm _ _)
    _ = c * condDen w B := sum_map_mul_left B c _

/-- "Taking out what is known": if `Y` is constant on the block, it factors
out of the conditional expectation. -/
theorem condNum_take_out {n : Nat} (w : Fin n → Nat) (X Y : Fin n → Int)
    (B : List (Fin n)) {y₀ : Int} (hY : ∀ ω ∈ B, Y ω = y₀) :
    condNum w (fun ω => X ω * Y ω) B = y₀ * condNum w X B := by
  calc (B.map (fun ω => (w ω : Int) * (X ω * Y ω))).sum
      = (B.map (fun ω => (w ω : Int) * (X ω * y₀))).sum :=
        sum_map_congr (fun ω hω => by rw [hY ω hω])
    _ = (B.map (fun ω => y₀ * ((w ω : Int) * X ω))).sum :=
        sum_map_congr (fun ω _ => by
          rw [← Int.mul_assoc, Int.mul_comm ((w ω : Int) * X ω) y₀])
    _ = y₀ * condNum w X B := sum_map_mul_left B y₀ _

/-- A constant on a block factors out of a plain weighted sum. -/
theorem sum_const_on_block {n : Nat} (w : Fin n → Nat) {B : List (Fin n)}
    {Y : Fin n → Int} {y₀ : Int} (hY : ∀ ω ∈ B, Y ω = y₀) :
    (B.map (fun ω => (w ω : Int) * Y ω)).sum
      = y₀ * (B.map (fun ω => (w ω : Int))).sum := by
  calc (B.map (fun ω => (w ω : Int) * Y ω)).sum
      = (B.map (fun ω => y₀ * (w ω : Int))).sum :=
        sum_map_congr (fun ω hω => by rw [hY ω hω, Int.mul_comm (w ω : Int) y₀])
    _ = y₀ * (B.map (fun ω => (w ω : Int))).sum := sum_map_mul_left B y₀ _

/-- `G` refines `F`: every `F`-block is a union (concatenation) of `G`-blocks. -/
def Coarser {n : Nat} (F G : FinPartition n) : Prop :=
  ∀ B ∈ F.blocks, ∃ Bs : List (List (Fin n)),
    (∀ B' ∈ Bs, B' ∈ G.blocks) ∧ B = Bs.flatten

theorem coarser_refl {n : Nat} (P : FinPartition n) : Coarser P P := by
  intro B hB
  exact ⟨[B], by simp [hB], by simp⟩

theorem flatten_subblocks {n : Nat} {G : FinPartition n}
    (Bs : List (List (Fin n)))
    (h : ∀ B' ∈ Bs, ∃ Cs : List (List (Fin n)),
      (∀ C ∈ Cs, C ∈ G.blocks) ∧ B' = Cs.flatten) :
    ∃ Ds : List (List (Fin n)), (∀ D ∈ Ds, D ∈ G.blocks)
      ∧ Bs.flatten = Ds.flatten := by
  induction Bs with
  | nil => exact ⟨[], by simp, by simp⟩
  | cons B' Bs ih =>
    obtain ⟨Cs, hCs, hBeq⟩ := h B' (by simp)
    obtain ⟨Ds, hDs, hEq⟩ := ih (fun B'' hB'' => h B'' (by simp [hB'']))
    refine ⟨Cs ++ Ds, ?_, ?_⟩
    · intro D hD
      rw [List.mem_append] at hD
      rcases hD with h | h
      · exact hCs D h
      · exact hDs D h
    · simp only [List.flatten_cons, List.flatten_append, hBeq, hEq]

theorem coarser_trans {n : Nat} {F G H : FinPartition n}
    (hFG : Coarser F G) (hGH : Coarser G H) : Coarser F H := by
  intro B hB
  obtain ⟨Bs, hBs, hBeq⟩ := hFG B hB
  obtain ⟨Ds, hDs, hEq⟩ := flatten_subblocks Bs (fun B' hB' => hGH B' (hBs B' hB'))
  exact ⟨Ds, hDs, by rw [hBeq, hEq]⟩

/-- Tower property, pair form: the `F`-pair of `X` is the sum of the
`G`-pairs of `X` over the `G`-blocks inside the `F`-block. -/
theorem cond_tower {n : Nat} (w : Fin n → Nat) (X : Fin n → Int)
    {F G : FinPartition n} (hFG : Coarser F G)
    {B : List (Fin n)} (hB : B ∈ F.blocks) :
    ∃ Bs : List (List (Fin n)), (∀ B' ∈ Bs, B' ∈ G.blocks)
      ∧ condNum w X B = (Bs.map (fun B' => condNum w X B')).sum
      ∧ condDen w B = (Bs.map (fun B' => condDen w B')).sum := by
  obtain ⟨Bs, hBs, hBeq⟩ := hFG B hB
  refine ⟨Bs, hBs, ?_, ?_⟩
  · rw [hBeq]
    simp only [condNum]
    exact sum_map_flatten Bs _
  · rw [hBeq]
    simp only [condDen]
    exact sum_map_flatten Bs _

/-- Total expectation, numerator: summing the block numerators recovers the
total weighted sum. -/
theorem condNum_total {n : Nat} (w : Fin n → Nat) (X : Fin n → Int)
    (P : FinPartition n) :
    ((List.finRange n).map (fun ω => (w ω : Int) * X ω)).sum
      = (P.blocks.map (fun B => condNum w X B)).sum := by
  rw [← P.covers]
  simp only [condNum]
  exact sum_map_flatten P.blocks _

/-- Total expectation, denominator: summing the block weights recovers the
total weight. -/
theorem condDen_total {n : Nat} (w : Fin n → Nat) (P : FinPartition n) :
    ((List.finRange n).map (fun ω => (w ω : Int))).sum
      = (P.blocks.map (fun B => condDen w B)).sum := by
  rw [← P.covers]
  simp only [condDen]
  exact sum_map_flatten P.blocks _

-- ============================================================
-- §4. Discrete martingales
-- ============================================================

/-- A discrete-time martingale: an adapted integer-valued process whose
next value, conditionally expected on the current information, equals its
current value (exact pair form, so no division is needed). In the finite
case every sum exists, so there is no separate integrability hypothesis. -/
structure Martingale {n : Nat} (w : Fin n → Nat) (F : Nat → FinPartition n)
    (X : Nat → Fin n → Int) : Prop where
  adapted : ∀ t, ∀ B ∈ (F t).blocks, ∀ ω₁ ∈ B, ∀ ω₂ ∈ B, X t ω₁ = X t ω₂
  martingale : ∀ t, ∀ B ∈ (F t).blocks, ∀ ω ∈ B,
    condNum w (X (t + 1)) B = X t ω * condDen w B

/-- A constant process is a martingale. -/
theorem martingale_const {n : Nat} (w : Fin n → Nat) (F : Nat → FinPartition n)
    (c : Int) : Martingale w F (fun _ _ => c) where
  adapted := by intro t B _ ω₁ _ ω₂ _; rfl
  martingale := by
    intro t B _ ω _
    exact condNum_const w c B

/-- A sum of martingales is a martingale. -/
theorem martingale_add {n : Nat} {w : Fin n → Nat} {F : Nat → FinPartition n}
    {X Y : Nat → Fin n → Int} (hX : Martingale w F X) (hY : Martingale w F Y) :
    Martingale w F (fun t ω => X t ω + Y t ω) where
  adapted := by
    intro t B hB ω₁ h₁ ω₂ h₂
    rw [hX.adapted t B hB ω₁ h₁ ω₂ h₂, hY.adapted t B hB ω₁ h₁ ω₂ h₂]
  martingale := by
    intro t B hB ω hω
    rw [condNum_add, hX.martingale t B hB ω hω, hY.martingale t B hB ω hω,
      ← Int.add_mul]

/-- A scalar multiple of a martingale is a martingale. -/
theorem martingale_smul {n : Nat} {w : Fin n → Nat} {F : Nat → FinPartition n}
    {X : Nat → Fin n → Int} (c : Int) (hX : Martingale w F X) :
    Martingale w F (fun t ω => c * X t ω) where
  adapted := by
    intro t B hB ω₁ h₁ ω₂ h₂
    rw [hX.adapted t B hB ω₁ h₁ ω₂ h₂]
  martingale := by
    intro t B hB ω hω
    rw [condNum_smul, hX.martingale t B hB ω hω, ← Int.mul_assoc]

/-- On one block, the conditional sum of the next value equals the weighted
sum of the current value. -/
theorem martingale_block_sum {n : Nat} {w : Fin n → Nat} {F : Nat → FinPartition n}
    {X : Nat → Fin n → Int} (hM : Martingale w F X) (t : Nat)
    {B : List (Fin n)} (hB : B ∈ (F t).blocks) :
    condNum w (X (t + 1)) B = (B.map (fun ω => (w ω : Int) * X t ω)).sum := by
  cases B with
  | nil => simp [condNum]
  | cons ω₀ rest =>
    rw [hM.martingale t _ hB ω₀ (by simp)]
    exact (sum_const_on_block w
      (fun ω hω => hM.adapted t _ hB ω hω ω₀ (by simp))).symm

/-- A martingale has constant total expectation over time. -/
theorem martingale_totalExp_const {n : Nat} {w : Fin n → Nat}
    {F : Nat → FinPartition n} {X : Nat → Fin n → Int}
    (hM : Martingale w F X) (t : Nat) :
    ((List.finRange n).map (fun ω => (w ω : Int) * X (t + 1) ω)).sum
      = ((List.finRange n).map (fun ω => (w ω : Int) * X t ω)).sum := by
  calc ((List.finRange n).map (fun ω => (w ω : Int) * X (t + 1) ω)).sum
      = ((F t).blocks.map (fun B => condNum w (X (t + 1)) B)).sum :=
        condNum_total w (X (t + 1)) (F t)
    _ = ((F t).blocks.map (fun B => (B.map (fun ω => (w ω : Int) * X t ω)).sum)).sum :=
        sum_map_congr (fun B hB => martingale_block_sum hM t hB)
    _ = ((List.finRange n).map (fun ω => (w ω : Int) * X t ω)).sum :=
        (condNum_total w (X t) (F t)).symm

-- ============================================================
-- §5. The algebra generated by a partition, and filtrations
-- ============================================================

/-- List membership, in Bool form (both levels: outcomes in blocks, and
blocks in block-lists). -/
theorem contains_iff_mem {α : Type} [BEq α] [LawfulBEq α] {B : List α} {x : α} :
    B.contains x = true ↔ x ∈ B := by simp

/-- The union of a list of blocks, as a Bool predicate on outcomes. -/
def unionOfBlocks {n : Nat} (Bs : List (List (Fin n))) : Fin n → Bool :=
  fun ω => Bs.any (fun B => B.contains ω)

/-- The algebra whose measurable sets are exactly the unions of blocks of
the partition. -/
def FinAlgebra.ofPartition {n : Nat} (P : FinPartition n) : FinAlgebra n where
  mem A := ∃ Bs : List (List (Fin n)), (∀ B ∈ Bs, B ∈ P.blocks)
    ∧ A = unionOfBlocks Bs
  univ_mem := by
    refine ⟨P.blocks, fun B hB => hB, ?_⟩
    funext ω
    obtain ⟨B, hB, hωB⟩ := P.exists_block ω
    simp only [unionOfBlocks]
    rw [eq_comm, List.any_eq_true]
    exact ⟨B, hB, contains_iff_mem.mpr hωB⟩
  compl_mem := by
    rintro A ⟨Bs, hBs, rfl⟩
    refine ⟨P.blocks.filter (fun B => !Bs.contains B), ?_, ?_⟩
    · intro B hB
      rw [List.mem_filter] at hB
      exact hB.1
    · funext ω
      show (!Bs.any (fun B => B.contains ω))
        = (P.blocks.filter (fun B => !Bs.contains B)).any (fun B => B.contains ω)
      by_cases h : Bs.any (fun B => B.contains ω) = true
      · have hRHS : (P.blocks.filter (fun B => !Bs.contains B)).any
            (fun B => B.contains ω) = false := by
          rw [List.any_eq_false]
          intro C hC
          rw [List.mem_filter] at hC
          obtain ⟨hCblocks, hCnot⟩ := hC
          cases hc : C.contains ω with
          | false => simp [hc]
          | true =>
            have hωC : ω ∈ C := contains_iff_mem.mp hc
            rw [List.any_eq_true] at h
            obtain ⟨B₂, hB₂, hcont₂⟩ := h
            have hωB₂ : ω ∈ B₂ := contains_iff_mem.mp hcont₂
            have hCB₂ : C = B₂ :=
              P.disjoint C hCblocks B₂ (hBs B₂ hB₂) ω hωC hωB₂
            have hCmem : C ∈ Bs := by rw [hCB₂]; exact hB₂
            exact absurd hCmem (by simpa using hCnot)
        simp only [h, hRHS, Bool.not_true]
      · have hfalse : Bs.any (fun B => B.contains ω) = false := by
          cases hc : Bs.any (fun B => B.contains ω) with
          | false => rfl
          | true => exact absurd hc h
        obtain ⟨B₀, hB₀, hωB₀⟩ := P.exists_block ω
        have hB₀not : B₀ ∉ Bs := by
          intro hmem
          apply h
          rw [List.any_eq_true]
          exact ⟨B₀, hmem, contains_iff_mem.mpr hωB₀⟩
        have hcont₀ : Bs.contains B₀ = false := by
          cases hc : Bs.contains B₀ with
          | false => rfl
          | true =>
            have hmem : B₀ ∈ Bs := contains_iff_mem.mp hc
            exact absurd hmem hB₀not
        have hB₀filt : B₀ ∈ P.blocks.filter (fun B => !Bs.contains B) := by
          rw [List.mem_filter]
          refine ⟨hB₀, ?_⟩
          show (!Bs.contains B₀) = true
          simp only [hcont₀, Bool.not_false]
        have hRHS : (P.blocks.filter (fun B => !Bs.contains B)).any
            (fun B => B.contains ω) = true := by
          rw [List.any_eq_true]
          exact ⟨B₀, hB₀filt, contains_iff_mem.mpr hωB₀⟩
        simp only [hfalse, hRHS, Bool.not_false]
  union_mem := by
    rintro A B ⟨Bs₁, h₁, rfl⟩ ⟨Bs₂, h₂, rfl⟩
    refine ⟨Bs₁ ++ Bs₂, ?_, ?_⟩
    · intro C hC
      rw [List.mem_append] at hC
      rcases hC with h | h
      · exact h₁ C h
      · exact h₂ C h
    · funext ω
      simp [unionOfBlocks, List.any_append]

/-- A filtration: an increasing family of finite algebras. -/
structure FinFiltration (n : Nat) where
  F : Nat → FinAlgebra n
  mono : ∀ s t, s ≤ t → ∀ A, (F s).mem A → (F t).mem A

/-- Coarsening, at the level of unions of blocks: every union of `F`-blocks
is also a union of `G`-blocks. -/
theorem unionOfBlocks_coarser {n : Nat} {F G : FinPartition n} (hFG : Coarser F G)
    (Bs : List (List (Fin n))) (hBs : ∀ B ∈ Bs, B ∈ F.blocks) :
    ∃ Ds : List (List (Fin n)), (∀ D ∈ Ds, D ∈ G.blocks)
      ∧ unionOfBlocks Bs = unionOfBlocks Ds := by
  induction Bs with
  | nil => exact ⟨[], by simp, rfl⟩
  | cons B Bs ih =>
    obtain ⟨Cs, hCs, hBeq⟩ := hFG B (hBs B (by simp))
    obtain ⟨Ds, hDs, hEq⟩ := ih (fun B' hB' => hBs B' (by simp [hB']))
    refine ⟨Cs ++ Ds, ?_, ?_⟩
    · intro D hD
      rw [List.mem_append] at hD
      rcases hD with h | h
      · exact hCs D h
      · exact hDs D h
    · funext ω
      show ((B :: Bs).any (fun C => C.contains ω))
        = ((Cs ++ Ds).any (fun C => C.contains ω))
      have hBany : B.contains ω = Cs.any (fun C => C.contains ω) := by
        apply Bool.eq_iff_iff.mpr
        constructor
        · intro h1
          rw [List.any_eq_true]
          have hωB : ω ∈ B := contains_iff_mem.mp h1
          rw [hBeq] at hωB
          obtain ⟨C, hC, hωC⟩ := List.mem_flatten.mp hωB
          exact ⟨C, hC, contains_iff_mem.mpr hωC⟩
        · intro h2
          rw [List.any_eq_true] at h2
          obtain ⟨C, hC, hcont⟩ := h2
          apply contains_iff_mem.mpr
          rw [hBeq]
          exact List.mem_flatten.mpr ⟨C, hC, contains_iff_mem.mp hcont⟩
      have hEqω := congrFun hEq ω
      simp only [unionOfBlocks] at hEqω
      simp only [List.any_cons, List.any_append]
      rw [hBany, hEqω]

/-- A monotone family of partitions gives a filtration. -/
def FinFiltration.ofPartitions {n : Nat} (P : Nat → FinPartition n)
    (hmono : ∀ s t, s ≤ t → Coarser (P s) (P t)) : FinFiltration n where
  F t := FinAlgebra.ofPartition (P t)
  mono := by
    intro s t hst A hA
    obtain ⟨Bs, hBs, rfl⟩ := hA
    obtain ⟨Ds, hDs, hEq⟩ := unionOfBlocks_coarser (hmono s t hst) Bs hBs
    exact ⟨Ds, hDs, hEq⟩

-- ============================================================
-- Kernel-dependency audit: everything above is proved from the definitions.
-- ============================================================

#print axioms finMeas_add_disjoint
#print axioms finMeas_compl
#print axioms FinAlgebra.empty_mem
#print axioms FinAlgebra.inter_mem
#print axioms FinPartition.exists_block
#print axioms condNum_add
#print axioms condNum_take_out
#print axioms cond_tower
#print axioms condNum_total
#print axioms martingale_const
#print axioms martingale_add
#print axioms martingale_totalExp_const
#print axioms FinAlgebra.ofPartition
#print axioms FinFiltration.ofPartitions
