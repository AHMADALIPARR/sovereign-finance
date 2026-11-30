-- ItoCalculus.lean — discrete stochastic integration and a discrete Ito
-- formula, in core Lean only (no Mathlib).
-- SPDX-License-Identifier: AGPL-3.0-only
-- Copyright (C) 2026 AHMADALIPARR
--
-- SCOPE (finite case, exact). The sample space is `Fin n` with
-- natural-number weights; processes are integer-valued. The stochastic
-- integral is the DISCRETE martingale transform
--   (H • M)_t = sum_{s < t} H_s * (M_{s+1} - M_s),
-- and the Ito formula is the DISCRETE one for squares (telescoping plus
-- the quadratic-variation correction). Both are proved below.
-- The CONTINUOUS Ito integral (simple-process integral extended by the
-- L^2 isometry) and the CONTINUOUS Ito formula are OPEN: they need
-- Mathlib MeasureTheory / Probability and real analysis, which this clone
-- does not have (no lakefile, no Mathlib dependency). The exact blockers
-- are listed at the end of this file. Nothing here is claimed about the
-- continuous objects.
-- This file is self-contained: the small finite-probability foundation it
-- needs is duplicated here (the clone has no Lake project, so files cannot
-- import each other). See Martingale.lean for the full development.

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

theorem sum_map_sub (xs : List α) (f g : α → Int) :
    (xs.map (fun x => f x - g x)).sum = (xs.map f).sum - (xs.map g).sum := by
  induction xs with
  | nil => simp
  | cons a as ih => simp [List.map_cons, List.sum_cons, ih]; omega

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

/-- Sum over a flattened list of blocks, grouped by block. -/
theorem sum_map_flatten {α : Type} (Bs : List (List α)) (f : α → Int) :
    (Bs.flatten.map f).sum = (Bs.map (fun B => (B.map f).sum)).sum := by
  induction Bs with
  | nil => simp
  | cons B Bs ih =>
    simp only [List.flatten_cons, List.map_append, sum_append_int, List.map_cons,
      List.sum_cons, ih]

/-- A sum of zeros is zero. -/
theorem sum_const_zero (xs : List α) :
    ((xs.map (fun _ => (0 : Int))).sum) = 0 := by
  induction xs with
  | nil => simp
  | cons a as ih => simp [ih]

-- ============================================================
-- §1. Partitions, conditional expectation, martingales (finite case)
-- ============================================================

/-- A partition of the finite space: a list of blocks whose concatenation
is exactly the list of all outcomes, with the disjointness stated directly. -/
structure FinPartition (n : Nat) where
  blocks : List (List (Fin n))
  covers : blocks.flatten = List.finRange n
  disjoint : ∀ B₁ ∈ blocks, ∀ B₂ ∈ blocks, ∀ ω, ω ∈ B₁ → ω ∈ B₂ → B₁ = B₂

namespace FinPartition

/-- Every outcome lies in some block. -/
theorem exists_block {n : Nat} (P : FinPartition n) (ω : Fin n) :
    ∃ B ∈ P.blocks, ω ∈ B := by
  have hω : ω ∈ List.finRange n := List.mem_ofFn.mpr ⟨ω, rfl⟩
  rw [← P.covers] at hω
  exact List.mem_flatten.mp hω

end FinPartition

/-- Numerator of `E[X | block B]`. -/
def condNum {n : Nat} (w : Fin n → Nat) (X : Fin n → Int) (B : List (Fin n)) : Int :=
  (B.map (fun ω => (w ω : Int) * X ω)).sum

/-- Denominator of `E[X | block B]`. -/
def condDen {n : Nat} (w : Fin n → Nat) (B : List (Fin n)) : Int :=
  (B.map (fun ω => (w ω : Int))).sum

theorem condNum_add {n : Nat} (w : Fin n → Nat) (X Y : Fin n → Int)
    (B : List (Fin n)) :
    condNum w (fun ω => X ω + Y ω) B = condNum w X B + condNum w Y B := by
  calc (B.map (fun ω => (w ω : Int) * (X ω + Y ω))).sum
      = (B.map (fun ω => (w ω : Int) * X ω + (w ω : Int) * Y ω)).sum :=
        sum_map_congr (fun ω _ => Int.mul_add _ _ _)
    _ = condNum w X B + condNum w Y B := sum_map_add B _ _

theorem condNum_sub {n : Nat} (w : Fin n → Nat) (X Y : Fin n → Int)
    (B : List (Fin n)) :
    condNum w (fun ω => X ω - Y ω) B = condNum w X B - condNum w Y B := by
  calc (B.map (fun ω => (w ω : Int) * (X ω - Y ω))).sum
      = (B.map (fun ω => (w ω : Int) * X ω - (w ω : Int) * Y ω)).sum :=
        sum_map_congr (fun ω _ => Int.mul_sub _ _ _)
    _ = condNum w X B - condNum w Y B := sum_map_sub B _ _

theorem condNum_smul {n : Nat} (w : Fin n → Nat) (c : Int) (X : Fin n → Int)
    (B : List (Fin n)) :
    condNum w (fun ω => c * X ω) B = c * condNum w X B := by
  calc (B.map (fun ω => (w ω : Int) * (c * X ω))).sum
      = (B.map (fun ω => c * ((w ω : Int) * X ω))).sum :=
        sum_map_congr (fun ω _ => by
          rw [← Int.mul_assoc, Int.mul_comm (w ω : Int) c, Int.mul_assoc])
    _ = c * condNum w X B := sum_map_mul_left B c _

theorem condNum_const {n : Nat} (w : Fin n → Nat) (c : Int) (B : List (Fin n)) :
    condNum w (fun _ => c) B = c * condDen w B := by
  calc (B.map (fun ω => (w ω : Int) * c)).sum
      = (B.map (fun ω => c * (w ω : Int))).sum :=
        sum_map_congr (fun ω _ => Int.mul_comm _ _)
    _ = c * condDen w B := sum_map_mul_left B c _

/-- Conditional sums agree when the integrands agree pointwise. -/
theorem condNum_congr {n : Nat} (w : Fin n → Nat) {X Y : Fin n → Int}
    (B : List (Fin n)) (h : ∀ ω, X ω = Y ω) :
    condNum w X B = condNum w Y B :=
  sum_map_congr (fun ω _ => by rw [h ω])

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

/-- A function constant on the blocks of a coarser partition is constant on
the blocks of any finer partition. -/
theorem constOn_of_coarser {n : Nat} {P Q : FinPartition n} (hPQ : Coarser P Q)
    {Y : Fin n → Int} (hY : ∀ B ∈ P.blocks, ∀ ω₁ ∈ B, ∀ ω₂ ∈ B, Y ω₁ = Y ω₂)
    {B : List (Fin n)} (hB : B ∈ Q.blocks) {ω₁ ω₂ : Fin n}
    (h₁ : ω₁ ∈ B) (h₂ : ω₂ ∈ B) : Y ω₁ = Y ω₂ := by
  obtain ⟨B', hB', hω₁'⟩ := P.exists_block ω₁
  obtain ⟨Cs, hCs, hBeq⟩ := hPQ B' hB'
  have hω₁C : ∃ C ∈ Cs, ω₁ ∈ C := by
    rw [hBeq] at hω₁'
    exact List.mem_flatten.mp hω₁'
  obtain ⟨C, hC, hω₁C⟩ := hω₁C
  have hCB : C = B := Q.disjoint C (hCs C hC) B hB ω₁ hω₁C h₁
  have hBsub : B ∈ Cs := by rw [← hCB]; exact hC
  have hω₂' : ω₂ ∈ B' := by
    rw [hBeq]
    exact List.mem_flatten.mpr ⟨B, hBsub, h₂⟩
  exact hY B' hB' ω₁ hω₁' ω₂ hω₂'

/-- A discrete-time martingale (finite case, exact pair form). -/
structure Martingale {n : Nat} (w : Fin n → Nat) (F : Nat → FinPartition n)
    (X : Nat → Fin n → Int) : Prop where
  adapted : ∀ t, ∀ B ∈ (F t).blocks, ∀ ω₁ ∈ B, ∀ ω₂ ∈ B, X t ω₁ = X t ω₂
  martingale : ∀ t, ∀ B ∈ (F t).blocks, ∀ ω ∈ B,
    condNum w (X (t + 1)) B = X t ω * condDen w B

/-- Total expectation, numerator: summing the block numerators recovers the
total weighted sum. -/
theorem condNum_total {n : Nat} (w : Fin n → Nat) (X : Fin n → Int)
    (P : FinPartition n) :
    ((List.finRange n).map (fun ω => (w ω : Int) * X ω)).sum
      = (P.blocks.map (fun B => condNum w X B)).sum := by
  rw [← P.covers]
  simp only [condNum]
  exact sum_map_flatten P.blocks _

-- ============================================================
-- §2. The discrete stochastic integral (martingale transform)
-- ============================================================

/-- The discrete stochastic integral of a predictable process `H` against
`M`: `(H • M)_t = sum_{s < t} H_s * (M_{s+1} - M_s)`. Predictable means
`H_t` is measurable with respect to `F_t` (constant on its blocks). -/
def stochInt {n : Nat} (H M : Nat → Fin n → Int) : Nat → Fin n → Int
  | 0 => fun _ => 0
  | t + 1 => fun ω => stochInt H M t ω + H t ω * (M (t + 1) ω - M t ω)

/-- The transform is adapted: `(H • M)_t` is constant on the blocks of `F_t`. -/
theorem stochInt_adapted {n : Nat} {w : Fin n → Nat} {F : Nat → FinPartition n}
    (hF : ∀ s t, s ≤ t → Coarser (F s) (F t))
    {H M : Nat → Fin n → Int}
    (hH : ∀ t, ∀ B ∈ (F t).blocks, ∀ ω₁ ∈ B, ∀ ω₂ ∈ B, H t ω₁ = H t ω₂)
    (hM : Martingale w F M) :
    ∀ t, ∀ B ∈ (F t).blocks, ∀ ω₁ ∈ B, ∀ ω₂ ∈ B,
      stochInt H M t ω₁ = stochInt H M t ω₂ := by
  intro t
  induction t with
  | zero => intro B _ ω₁ _ ω₂ _; rfl
  | succ t ih =>
    intro B hB ω₁ h₁ ω₂ h₂
    have hSI : stochInt H M t ω₁ = stochInt H M t ω₂ :=
      constOn_of_coarser (hF t (t + 1) (by omega))
        (fun B' hB' => ih B' hB') hB h₁ h₂
    have hHt : H t ω₁ = H t ω₂ :=
      constOn_of_coarser (hF t (t + 1) (by omega))
        (fun B' hB' => hH t B' hB') hB h₁ h₂
    have hM1 : M (t + 1) ω₁ = M (t + 1) ω₂ :=
      hM.adapted (t + 1) B hB ω₁ h₁ ω₂ h₂
    have hMt : M t ω₁ = M t ω₂ :=
      constOn_of_coarser (hF t (t + 1) (by omega))
        (fun B' hB' => hM.adapted t B' hB') hB h₁ h₂
    show stochInt H M t ω₁ + H t ω₁ * (M (t + 1) ω₁ - M t ω₁)
      = stochInt H M t ω₂ + H t ω₂ * (M (t + 1) ω₂ - M t ω₂)
    rw [hSI, hHt, hM1, hMt]

/-- The martingale transform of a martingale by a predictable process is a
martingale. -/
theorem stochInt_martingale {n : Nat} {w : Fin n → Nat} {F : Nat → FinPartition n}
    (hF : ∀ s t, s ≤ t → Coarser (F s) (F t))
    {H M : Nat → Fin n → Int}
    (hH : ∀ t, ∀ B ∈ (F t).blocks, ∀ ω₁ ∈ B, ∀ ω₂ ∈ B, H t ω₁ = H t ω₂)
    (hM : Martingale w F M) : Martingale w F (stochInt H M) where
  adapted := stochInt_adapted hF hH hM
  martingale := by
    intro t B hB ω hω
    -- Goal: condNum (stochInt (t+1)) B = stochInt t ω * condDen B.
    show condNum w (fun ω' => stochInt H M t ω' + H t ω' * (M (t + 1) ω' - M t ω')) B
      = stochInt H M t ω * condDen w B
    -- First summand: the transform at time t is F_t-measurable, so its
    -- conditional sum is its value times the block weight.
    have h1 : condNum w (stochInt H M t) B = stochInt H M t ω * condDen w B := by
      calc condNum w (stochInt H M t) B
          = (B.map (fun ω' => (w ω' : Int) * stochInt H M t ω)).sum :=
            sum_map_congr (fun ω' hω' =>
              by rw [stochInt_adapted hF hH hM t B hB ω' hω' ω hω])
        _ = stochInt H M t ω * condDen w B := sum_const_on_block w (fun _ _ => rfl)
    -- Second summand: take out H_t (known at time t); the increment of M
    -- has conditional mean zero by the martingale property.
    have hconst : condNum w (M t) B = M t ω * condDen w B := by
      calc condNum w (M t) B
          = (B.map (fun ω' => (w ω' : Int) * M t ω)).sum :=
            sum_map_congr (fun ω' hω' => by rw [hM.adapted t B hB ω' hω' ω hω])
        _ = M t ω * condDen w B := sum_const_on_block w (fun _ _ => rfl)
    have hzero : condNum w (fun ω' => M (t + 1) ω' - M t ω') B = 0 := by
      rw [condNum_sub, hM.martingale t B hB ω hω, hconst]
      omega
    have h2 : condNum w (fun ω' => H t ω' * (M (t + 1) ω' - M t ω')) B = 0 := by
      calc condNum w (fun ω' => H t ω' * (M (t + 1) ω' - M t ω')) B
          = condNum w (fun ω' => (M (t + 1) ω' - M t ω') * H t ω') B :=
            condNum_congr w B (fun ω' => Int.mul_comm _ _)
        _ = H t ω * condNum w (fun ω' => M (t + 1) ω' - M t ω') B :=
            condNum_take_out w _ (H t) B (fun ω' hω' => hH t B hB ω' hω' ω hω)
        _ = H t ω * 0 := by rw [hzero]
        _ = 0 := Int.mul_zero _
    rw [condNum_add, h1, h2, Int.add_zero]

-- ============================================================
-- §3. Quadratic variation and the discrete Ito formula
-- ============================================================

/-- Quadratic variation: `[M]_t = sum_{s < t} (M_{s+1} - M_s)^2`. -/
def quadVar {n : Nat} (M : Nat → Fin n → Int) : Nat → Fin n → Int
  | 0 => fun _ => 0
  | t + 1 => fun ω => quadVar M t ω + (M (t + 1) ω - M t ω) * (M (t + 1) ω - M t ω)

/-- One-step square expansion (the algebraic heart of the Ito formula). -/
theorem sq_step (a d : Int) :
    (a + d) * (a + d) = a * a + 2 * (a * d) + d * d := by
  rw [Int.add_mul, Int.mul_add, Int.mul_add, Int.mul_comm d a]
  omega

/-- Discrete Ito formula for squares: the change in `M^2` is twice the
stochastic integral of `M` against itself plus the quadratic variation. -/
theorem discrete_ito_sq {n : Nat} (M : Nat → Fin n → Int) (t : Nat) (ω : Fin n) :
    M t ω * M t ω
      = M 0 ω * M 0 ω + 2 * stochInt M M t ω + quadVar M t ω := by
  induction t with
  | zero => simp [stochInt, quadVar]
  | succ t ih =>
    have hdecomp : M (t + 1) ω = M t ω + (M (t + 1) ω - M t ω) := by omega
    have hLHS : M (t + 1) ω * M (t + 1) ω
        = (M t ω + (M (t + 1) ω - M t ω)) * (M t ω + (M (t + 1) ω - M t ω)) := by
      congr 1 <;> exact hdecomp
    show M (t + 1) ω * M (t + 1) ω
      = M 0 ω * M 0 ω
        + 2 * (stochInt M M t ω + M t ω * (M (t + 1) ω - M t ω))
        + (quadVar M t ω + (M (t + 1) ω - M t ω) * (M (t + 1) ω - M t ω))
    rw [hLHS, sq_step, ih]
    omega

-- ============================================================
-- §4. Total expectation and the discrete Ito isometry
-- ============================================================

/-- Total (unconditional) expectation: the weighted sum over the space. -/
def totalExp {n : Nat} (w : Fin n → Nat) (X : Fin n → Int) : Int :=
  ((List.finRange n).map (fun ω => (w ω : Int) * X ω)).sum

theorem totalExp_congr {n : Nat} (w : Fin n → Nat) {X Y : Fin n → Int}
    (h : ∀ ω, X ω = Y ω) : totalExp w X = totalExp w Y :=
  sum_map_congr (fun ω _ => by rw [h ω])

theorem totalExp_add {n : Nat} (w : Fin n → Nat) (X Y : Fin n → Int) :
    totalExp w (fun ω => X ω + Y ω) = totalExp w X + totalExp w Y := by
  calc totalExp w (fun ω => X ω + Y ω)
      = ((List.finRange n).map
          (fun ω => (w ω : Int) * X ω + (w ω : Int) * Y ω)).sum :=
        sum_map_congr (fun ω _ => Int.mul_add _ _ _)
    _ = totalExp w X + totalExp w Y := sum_map_add _ _ _

theorem totalExp_smul {n : Nat} (w : Fin n → Nat) (c : Int) (X : Fin n → Int) :
    totalExp w (fun ω => c * X ω) = c * totalExp w X := by
  calc totalExp w (fun ω => c * X ω)
      = ((List.finRange n).map (fun ω => c * ((w ω : Int) * X ω))).sum :=
        sum_map_congr (fun ω _ => by
          rw [← Int.mul_assoc, Int.mul_comm (w ω : Int) c, Int.mul_assoc])
    _ = c * totalExp w X := sum_map_mul_left _ c _

/-- Orthogonality of a martingale increment against anything known at time
`t`: its total expectation is zero. -/
theorem totalExp_incr_zero {n : Nat} {w : Fin n → Nat} {F : Nat → FinPartition n}
    {M : Nat → Fin n → Int} (hM : Martingale w F M) (t : Nat)
    {Y : Fin n → Int}
    (hY : ∀ B ∈ (F t).blocks, ∀ ω₁ ∈ B, ∀ ω₂ ∈ B, Y ω₁ = Y ω₂) :
    totalExp w (fun ω => Y ω * (M (t + 1) ω - M t ω)) = 0 := by
  calc totalExp w (fun ω => Y ω * (M (t + 1) ω - M t ω))
      = ((F t).blocks.map
          (fun B => condNum w (fun ω => Y ω * (M (t + 1) ω - M t ω)) B)).sum :=
        condNum_total w _ (F t)
    _ = ((F t).blocks.map (fun _ => (0 : Int))).sum := by
        apply sum_map_congr
        intro B hB
        cases B with
        | nil => simp [condNum]
        | cons ω₀ rest =>
          calc condNum w (fun ω => Y ω * (M (t + 1) ω - M t ω)) (ω₀ :: rest)
              = condNum w (fun ω => (M (t + 1) ω - M t ω) * Y ω) (ω₀ :: rest) :=
                condNum_congr w _ (fun ω => Int.mul_comm _ _)
            _ = Y ω₀ * condNum w (fun ω => M (t + 1) ω - M t ω) (ω₀ :: rest) :=
                condNum_take_out w _ Y _ (fun ω hω => hY _ hB ω hω ω₀ (by simp))
            _ = Y ω₀ * 0 := by
                congr 1
                rw [condNum_sub, hM.martingale t _ hB ω₀ (by simp)]
                have hconst : condNum w (M t) (ω₀ :: rest) = M t ω₀ * condDen w (ω₀ :: rest) := by
                  calc condNum w (M t) (ω₀ :: rest)
                      = ((ω₀ :: rest).map (fun ω => (w ω : Int) * M t ω₀)).sum :=
                        sum_map_congr (fun ω hω => by
                          rw [hM.adapted t _ hB ω hω ω₀ (by simp)])
                    _ = M t ω₀ * condDen w (ω₀ :: rest) :=
                        sum_const_on_block w (fun _ _ => rfl)
                rw [hconst]
                omega
            _ = 0 := Int.mul_zero _
    _ = 0 := sum_const_zero _

/-- Quadratic variation of the transform: `[H • M]_t = sum_{s<t} (H_s ΔM_s)^2`. -/
def stochQuadVar {n : Nat} (H M : Nat → Fin n → Int) : Nat → Fin n → Int
  | 0 => fun _ => 0
  | t + 1 => fun ω => stochQuadVar H M t ω
      + (H t ω * (M (t + 1) ω - M t ω)) * (H t ω * (M (t + 1) ω - M t ω))

/-- Discrete Ito isometry: the total expectation of the squared transform
equals the total expectation of its quadratic variation. -/
theorem discrete_ito_isometry {n : Nat} {w : Fin n → Nat} {F : Nat → FinPartition n}
    (hF : ∀ s t, s ≤ t → Coarser (F s) (F t))
    {H M : Nat → Fin n → Int}
    (hH : ∀ t, ∀ B ∈ (F t).blocks, ∀ ω₁ ∈ B, ∀ ω₂ ∈ B, H t ω₁ = H t ω₂)
    (hM : Martingale w F M) (t : Nat) :
    totalExp w (fun ω => stochInt H M t ω * stochInt H M t ω)
      = totalExp w (fun ω => stochQuadVar H M t ω) := by
  induction t with
  | zero => simp [totalExp, stochInt, stochQuadVar]
  | succ t ih =>
    -- The cross term vanishes by orthogonality of the increment.
    have horth : totalExp w
        (fun ω => stochInt H M t ω * (H t ω * (M (t + 1) ω - M t ω))) = 0 := by
      have h := totalExp_incr_zero hM t
        (Y := fun ω => stochInt H M t ω * H t ω) (by
          intro B hB ω₁ h₁ ω₂ h₂
          show stochInt H M t ω₁ * H t ω₁ = stochInt H M t ω₂ * H t ω₂
          rw [stochInt_adapted hF hH hM t B hB ω₁ h₁ ω₂ h₂,
            hH t B hB ω₁ h₁ ω₂ h₂])
      have hassoc := totalExp_congr w
        (fun ω => Int.mul_assoc (stochInt H M t ω) (H t ω) (M (t + 1) ω - M t ω))
      rw [hassoc] at h
      exact h
    have hpt : ∀ ω, stochInt H M (t + 1) ω * stochInt H M (t + 1) ω
        = stochInt H M t ω * stochInt H M t ω
          + 2 * (stochInt H M t ω * (H t ω * (M (t + 1) ω - M t ω)))
          + (H t ω * (M (t + 1) ω - M t ω)) * (H t ω * (M (t + 1) ω - M t ω)) := by
      intro ω
      show (stochInt H M t ω + H t ω * (M (t + 1) ω - M t ω))
          * (stochInt H M t ω + H t ω * (M (t + 1) ω - M t ω)) = _
      exact sq_step _ _
    calc totalExp w (fun ω => stochInt H M (t + 1) ω * stochInt H M (t + 1) ω)
        = totalExp w (fun ω => stochInt H M t ω * stochInt H M t ω
            + 2 * (stochInt H M t ω * (H t ω * (M (t + 1) ω - M t ω)))
            + (H t ω * (M (t + 1) ω - M t ω)) * (H t ω * (M (t + 1) ω - M t ω))) :=
          totalExp_congr w hpt
      _ = totalExp w (fun ω => stochInt H M t ω * stochInt H M t ω)
          + totalExp w (fun ω => 2 * (stochInt H M t ω * (H t ω * (M (t + 1) ω - M t ω))))
          + totalExp w (fun ω => (H t ω * (M (t + 1) ω - M t ω))
              * (H t ω * (M (t + 1) ω - M t ω))) := by
          rw [totalExp_add, totalExp_add]
      _ = totalExp w (fun ω => stochInt H M t ω * stochInt H M t ω)
          + 2 * totalExp w (fun ω => stochInt H M t ω * (H t ω * (M (t + 1) ω - M t ω)))
          + totalExp w (fun ω => (H t ω * (M (t + 1) ω - M t ω))
              * (H t ω * (M (t + 1) ω - M t ω))) := by
          rw [totalExp_smul]
      _ = totalExp w (fun ω => stochInt H M t ω * stochInt H M t ω)
          + 2 * 0
          + totalExp w (fun ω => (H t ω * (M (t + 1) ω - M t ω))
              * (H t ω * (M (t + 1) ω - M t ω))) := by
          rw [horth]
      _ = totalExp w (fun ω => stochQuadVar H M t ω)
          + totalExp w (fun ω => (H t ω * (M (t + 1) ω - M t ω))
              * (H t ω * (M (t + 1) ω - M t ω))) := by
          rw [ih]; omega
      _ = totalExp w (fun ω => stochQuadVar H M (t + 1) ω) := by
          rw [← totalExp_add]
          apply totalExp_congr
          intro ω
          rfl

-- ============================================================
-- §5. What is OPEN (continuous case): exact blockers
-- ============================================================
-- The following are NOT proved here and are NOT claimed anywhere in this
-- file. Each needs a library this clone does not have:
-- (1) The continuous Ito integral (definition for simple processes and
--     extension by the L^2 isometry): needs Mathlib MeasureTheory
--     (Bochner integral, L^2 spaces, `MeasureTheory.Integral`) and
--     Probability (Brownian motion, filtrations on general spaces).
-- (2) The continuous Ito formula (change of variables for Ito processes):
--     needs (1) plus Mathlib real analysis (derivatives, `Real.exp`,
--     `Real.log`, the fundamental theorem of calculus).
-- (3) Brownian motion itself (existence, continuity of paths, independent
--     increments): needs Mathlib Probability (`ProbabilityTheory`) and
--     real analysis.
-- No lakefile exists in this clone, so no Mathlib dependency can be used
-- without adding one; the standing rule for this workstream is to record
-- that as the blocker rather than add the dependency unilaterally.

-- ============================================================
-- Kernel-dependency audit
-- ============================================================

#print axioms stochInt_martingale
#print axioms discrete_ito_sq
#print axioms discrete_ito_isometry
#print axioms totalExp_incr_zero
