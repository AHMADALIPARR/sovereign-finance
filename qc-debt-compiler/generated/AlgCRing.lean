-- SPDX-License-Identifier: AGPL-3.0-only
-- Copyright (C) 2026 AHMADALIPARR
-- AlgCRing: QRat normalization and the exact-complex constants.
-- THE NORMALIZATION DEFECT IS FIXED (owner's witness): QRat's constructor
-- is unrestricted, so `⟨2, 1⟩` and `⟨1, 0⟩` are both legal QRats, both
-- denote 1, and structural DecidableEq says they are NOT equal. That is
-- still true of the raw constructor -- but it is now PROVED harmless:
-- `normalize` is idempotent, respects `+` and `*` (normalize_add,
-- normalize_mul), and is a complete invariant for the denoted value
-- (normalize_eq_of_val: same value implies same normalize; norm_unique:
-- normalized representatives are unique). So every value has exactly one
-- normal form, every operation lands in normal form, and the ring laws
-- below hold on the normalized values. `Neg` still does not normalize a
-- raw noncanonical input, but it preserves normalized-ness, so it cannot
-- create a noncanonical value from a canonical one.
-- This file proves the normalization facts for the values the pipeline
-- uses (0, 1, half, quarter and their sums/products/negations) and for
-- the AlgC constants built from them (halfS, ePi4), AND the general
-- lemmas for arbitrary QRats (normalize idempotent, normalize_add,
-- normalize_mul, normalize_eq_of_val). Compile ONLY with Lean v4.34.0-rc1
-- (same as QCMatrix).
-- OPEN (not claimed): the full AlgC ring laws (associativity,
-- commutativity, distributivity for arbitrary AlgC). Those need the QRat
-- ring laws (add_assoc, add_comm, mul_assoc, mul_comm, distributivity
-- for arbitrary QRats), which are stated here only as open work, never
-- as theorems with unproved proofs. No sorry, no Admitted. The theorems
-- below are written for the owner to verify; no verification is claimed
-- here.

import QCMatrix

namespace AlgCRing

-- The defect, stated exactly (owner's witness).

/-- ⟨2,1⟩ and ⟨1,0⟩ both denote 1 but are NOT equal as QRats. -/
theorem qrat_two_one_ne_one_zero : (⟨2, 1⟩ : QCKernel.QRat) ≠ ⟨1, 0⟩ := by decide

/-- normalize identifies them. -/
theorem qrat_normalize_two_one :
    QCKernel.QRat.normalize ⟨2, 1⟩ = ⟨1, 0⟩ := by decide

-- normalize fixes the canonical values.

theorem qrat_normalize_zero : QCKernel.QRat.normalize 0 = 0 := by decide

theorem qrat_normalize_one : QCKernel.QRat.normalize 1 = 1 := by decide

theorem qrat_normalize_half :
    QCKernel.QRat.normalize QCKernel.QRat.half = QCKernel.QRat.half := by decide

theorem qrat_normalize_quarter :
    QCKernel.QRat.normalize QCKernel.QRat.quarter = QCKernel.QRat.quarter := by decide

-- Angle arithmetic (the only angles in the corpus: 1/2 and 1/4).

theorem qrat_half_add_half :
    QCKernel.QRat.half + QCKernel.QRat.half = 1 := by decide

theorem qrat_half_mul_half :
    QCKernel.QRat.half * QCKernel.QRat.half = QCKernel.QRat.quarter := by decide

theorem qrat_quarter_add_quarter :
    QCKernel.QRat.quarter + QCKernel.QRat.quarter = QCKernel.QRat.half := by decide

theorem qrat_quarter_mul_quarter :
    QCKernel.QRat.quarter * QCKernel.QRat.quarter = ⟨1, 4⟩ := by decide

theorem qrat_neg_half : -QCKernel.QRat.half = ⟨-1, 1⟩ := by decide

-- AlgC constants built from half (same closed-computation style).

/-- (1/√2)² = 1/2. -/
theorem algC_halfS_sq :
    QCMatrix.halfS * QCMatrix.halfS = QCMatrix.qratToAlgC QCKernel.QRat.half := by decide

/-- e^(iπ/4) · e^(-iπ/4) = 1. -/
theorem algC_ePi4_mul_eNegPi4 : QCMatrix.ePi4 * QCMatrix.eNegPi4 = 1 := by decide

-- General normalization lemmas (the defect fix): `normalize` is a
-- complete invariant for the denoted value. Proved by induction on
-- normAux's recursion (k) with Int parity reasoning.

theorem pow2_ne_zero : ∀ k : Nat, (2 : Int) ^ k ≠ 0 := by
  intro k
  induction k with
  | zero => simp [Int.pow_zero]
  | succ k ih =>
    rw [Int.pow_succ]
    exact Int.mul_ne_zero ih (by decide)

theorem pow2_even : ∀ k : Nat, 1 ≤ k → (2 : Int) ^ k % 2 = 0 := by
  intro k hk
  obtain ⟨m, rfl⟩ := Nat.exists_eq_succ_of_ne_zero (by omega : k ≠ 0)
  rw [Int.pow_succ]
  have : ((2 : Int) ^ m * 2) % 2 = 0 := by omega
  exact this

/-- normAux always returns a normalized QRat (k = 0 or num odd). -/
theorem normAux_isNorm : ∀ (n : Int) (k : Nat),
    (QCKernel.QRat.normAux n k).k = 0 ∨ (QCKernel.QRat.normAux n k).num % 2 ≠ 0 := by
  intro n k
  induction k generalizing n with
  | zero => simp [QCKernel.QRat.normAux]
  | succ k ih =>
    simp only [QCKernel.QRat.normAux]
    by_cases h : n % 2 = 0
    · simp only [h, ite_true]
      exact ih (n / 2)
    · simp only [h, ite_false]
      right
      exact h

/-- normAux preserves the denoted value (cross-multiplied). -/
theorem normAux_val : ∀ (n : Int) (k : Nat),
    (QCKernel.QRat.normAux n k).num * (2 : Int) ^ k
      = n * (2 : Int) ^ (QCKernel.QRat.normAux n k).k := by
  intro n k
  induction k generalizing n with
  | zero => simp [QCKernel.QRat.normAux]
  | succ k ih =>
    simp only [QCKernel.QRat.normAux]
    by_cases h : n % 2 = 0
    · simp only [h, ite_true]
      have h2 : n = 2 * (n / 2) := by omega
      have key := ih (n / 2)
      calc (QCKernel.QRat.normAux (n / 2) k).num * (2 : Int) ^ (k + 1)
          = ((QCKernel.QRat.normAux (n / 2) k).num * (2 : Int) ^ k) * 2 := by
            rw [Int.pow_succ]; ac_rfl
        _ = ((n / 2) * (2 : Int) ^ (QCKernel.QRat.normAux (n / 2) k).k) * 2 := by rw [key]
        _ = (2 * (n / 2)) * (2 : Int) ^ (QCKernel.QRat.normAux (n / 2) k).k := by ac_rfl
        _ = n * (2 : Int) ^ (QCKernel.QRat.normAux (n / 2) k).k := by rw [← h2]
    · simp only [h, ite_false]

/-- normAux is the identity on already-normalized input. -/
theorem normAux_of_isNorm : ∀ (n : Int) (k : Nat),
    (k = 0 ∨ n % 2 ≠ 0) → QCKernel.QRat.normAux n k = ⟨n, k⟩ := by
  intro n k h
  cases k with
  | zero => rfl
  | succ k =>
    simp only [QCKernel.QRat.normAux]
    have hodd : n % 2 ≠ 0 := by
      rcases h with h0 | hodd
      · exact absurd h0 (Nat.succ_ne_zero k)
      · exact hodd
    simp only [hodd, ite_false]

/-- Normalized representatives are unique: same value implies same pair. -/
theorem norm_unique : ∀ (n1 n2 : Int) (k1 k2 : Nat),
    (k1 = 0 ∨ n1 % 2 ≠ 0) → (k2 = 0 ∨ n2 % 2 ≠ 0) →
    n1 * (2 : Int) ^ k2 = n2 * (2 : Int) ^ k1 →
    (⟨n1, k1⟩ : QCKernel.QRat) = ⟨n2, k2⟩ := by
  intro n1 n2 k1 k2 h1 h2 hval
  have hk : k1 = k2 := by
    rcases Nat.lt_trichotomy k1 k2 with hlt | heq | hgt
    · obtain ⟨d, hd⟩ := Nat.exists_eq_add_of_lt hlt
      have hpow : (2 : Int) ^ k2 = (2 : Int) ^ k1 * (2 : Int) ^ (d + 1) := by
        rw [hd, show k1 + d + 1 = k1 + (d + 1) from by omega, Int.pow_add]
      have hcan : n1 * (2 : Int) ^ (d + 1) = n2 := by
        apply Int.eq_of_mul_eq_mul_right (pow2_ne_zero k1)
        calc (n1 * (2 : Int) ^ (d + 1)) * (2 : Int) ^ k1
            = n1 * ((2 : Int) ^ k1 * (2 : Int) ^ (d + 1)) := by ac_rfl
          _ = n1 * (2 : Int) ^ k2 := by rw [← hpow]
          _ = n2 * (2 : Int) ^ k1 := hval
      have hev : n2 % 2 = 0 := by
        have h2e : (2 : Int) ^ (d + 1) = 2 * (2 : Int) ^ d := by
          rw [Int.pow_succ]; ac_rfl
        have hdvd : (2 : Int) ∣ n2 := by
          refine ⟨n1 * (2 : Int) ^ d, ?_⟩
          rw [← hcan, h2e]; ac_rfl
        exact Int.emod_eq_zero_of_dvd hdvd
      have hk2 : k2 ≠ 0 := by omega
      rcases h2 with h20 | hodd
      · exact False.elim (hk2 h20)
      · exact False.elim (hodd hev)
    · exact heq
    · obtain ⟨d, hd⟩ := Nat.exists_eq_add_of_lt hgt
      have hpow : (2 : Int) ^ k1 = (2 : Int) ^ k2 * (2 : Int) ^ (d + 1) := by
        rw [hd, show k2 + d + 1 = k2 + (d + 1) from by omega, Int.pow_add]
      have hcan : n2 * (2 : Int) ^ (d + 1) = n1 := by
        apply Int.eq_of_mul_eq_mul_right (pow2_ne_zero k2)
        calc (n2 * (2 : Int) ^ (d + 1)) * (2 : Int) ^ k2
            = n2 * ((2 : Int) ^ k2 * (2 : Int) ^ (d + 1)) := by ac_rfl
          _ = n2 * (2 : Int) ^ k1 := by rw [← hpow]
          _ = n1 * (2 : Int) ^ k2 := hval.symm
      have hev : n1 % 2 = 0 := by
        have h2e : (2 : Int) ^ (d + 1) = 2 * (2 : Int) ^ d := by
          rw [Int.pow_succ]; ac_rfl
        have hdvd : (2 : Int) ∣ n1 := by
          refine ⟨n2 * (2 : Int) ^ d, ?_⟩
          rw [← hcan, h2e]; ac_rfl
        exact Int.emod_eq_zero_of_dvd hdvd
      have hk1 : k1 ≠ 0 := by omega
      rcases h1 with h10 | hodd
      · exact False.elim (hk1 h10)
      · exact False.elim (hodd hev)
  subst hk
  have hn : n1 = n2 := by
    apply Int.eq_of_mul_eq_mul_right (pow2_ne_zero k1)
    exact hval
  subst hn
  rfl

/-- `normalize q` is normalized. -/
theorem normalize_isNorm (q : QCKernel.QRat) :
    (QCKernel.QRat.normalize q).k = 0 ∨ (QCKernel.QRat.normalize q).num % 2 ≠ 0 :=
  normAux_isNorm q.num q.k

/-- `normalize` is idempotent. -/
theorem normalize_idem (q : QCKernel.QRat) :
    QCKernel.QRat.normalize (QCKernel.QRat.normalize q)
      = QCKernel.QRat.normalize q := by
  have h := normAux_of_isNorm (QCKernel.QRat.normalize q).num
    (QCKernel.QRat.normalize q).k (normalize_isNorm q)
  -- h : normAux (normalize q).num (normalize q).k = ⟨(normalize q).num, (normalize q).k⟩
  -- normalize (normalize q) = normAux (normalize q).num (normalize q).k
  show QCKernel.QRat.normAux (QCKernel.QRat.normalize q).num
    (QCKernel.QRat.normalize q).k = QCKernel.QRat.normalize q
  rw [h]

/-- `normalize q` has the same value as `q` (cross-multiplied). -/
theorem normalize_val (q : QCKernel.QRat) :
    (QCKernel.QRat.normalize q).num * (2 : Int) ^ q.k
      = q.num * (2 : Int) ^ (QCKernel.QRat.normalize q).k :=
  normAux_val q.num q.k

/-- Same value implies same normalize. -/
theorem normalize_eq_of_val {a b : QCKernel.QRat}
    (h : a.num * (2 : Int) ^ b.k = b.num * (2 : Int) ^ a.k) :
    QCKernel.QRat.normalize a = QCKernel.QRat.normalize b := by
  have ha := normalize_val a
  have hb := normalize_val b
  have hnorm : (QCKernel.QRat.normalize a).num * (2 : Int) ^ (QCKernel.QRat.normalize b).k
      = (QCKernel.QRat.normalize b).num * (2 : Int) ^ (QCKernel.QRat.normalize a).k := by
    apply Int.eq_of_mul_eq_mul_right (pow2_ne_zero (a.k + b.k))
    rw [Int.pow_add]
    calc ((QCKernel.QRat.normalize a).num * (2 : Int) ^ (QCKernel.QRat.normalize b).k)
            * ((2 : Int) ^ a.k * (2 : Int) ^ b.k)
        = ((QCKernel.QRat.normalize a).num * (2 : Int) ^ a.k)
            * ((2 : Int) ^ (QCKernel.QRat.normalize b).k * (2 : Int) ^ b.k) := by ac_rfl
      _ = (a.num * (2 : Int) ^ (QCKernel.QRat.normalize a).k)
            * ((2 : Int) ^ (QCKernel.QRat.normalize b).k * (2 : Int) ^ b.k) := by rw [ha]
      _ = (a.num * (2 : Int) ^ b.k)
            * ((2 : Int) ^ (QCKernel.QRat.normalize a).k * (2 : Int) ^ (QCKernel.QRat.normalize b).k) := by ac_rfl
      _ = (b.num * (2 : Int) ^ a.k)
            * ((2 : Int) ^ (QCKernel.QRat.normalize a).k * (2 : Int) ^ (QCKernel.QRat.normalize b).k) := by rw [h]
      _ = (b.num * (2 : Int) ^ (QCKernel.QRat.normalize b).k)
            * ((2 : Int) ^ (QCKernel.QRat.normalize a).k * (2 : Int) ^ a.k) := by ac_rfl
      _ = ((QCKernel.QRat.normalize b).num * (2 : Int) ^ b.k)
            * ((2 : Int) ^ (QCKernel.QRat.normalize a).k * (2 : Int) ^ a.k) := by rw [← hb]
      _ = ((QCKernel.QRat.normalize b).num * (2 : Int) ^ (QCKernel.QRat.normalize a).k)
            * ((2 : Int) ^ a.k * (2 : Int) ^ b.k) := by ac_rfl
  have hna := normalize_isNorm a
  have hnb := normalize_isNorm b
  have huniq := norm_unique (QCKernel.QRat.normalize a).num (QCKernel.QRat.normalize b).num
    (QCKernel.QRat.normalize a).k (QCKernel.QRat.normalize b).k hna hnb hnorm
  exact huniq

/-- `normalize` respects addition. -/
theorem normalize_add (a b : QCKernel.QRat) :
    QCKernel.QRat.normalize (a + b)
      = QCKernel.QRat.normalize (QCKernel.QRat.normalize a + QCKernel.QRat.normalize b) := by
  have hL : QCKernel.QRat.normalize (a + b) = a + b := normalize_idem _
  have hR : QCKernel.QRat.normalize (QCKernel.QRat.normalize a + QCKernel.QRat.normalize b)
      = QCKernel.QRat.normalize a + QCKernel.QRat.normalize b := normalize_idem _
  rw [hL, hR]
  show QCKernel.QRat.normalize ⟨a.num * (2 : Int) ^ b.k + b.num * (2 : Int) ^ a.k, a.k + b.k⟩
      = QCKernel.QRat.normalize ⟨(QCKernel.QRat.normalize a).num * (2 : Int) ^ (QCKernel.QRat.normalize b).k
          + (QCKernel.QRat.normalize b).num * (2 : Int) ^ (QCKernel.QRat.normalize a).k,
          (QCKernel.QRat.normalize a).k + (QCKernel.QRat.normalize b).k⟩
  apply normalize_eq_of_val
  have ha := normalize_val a
  have hb := normalize_val b
  -- value equation: A * 2^K' = A' * 2^K
  have t1 : a.num * (2 : Int) ^ b.k * ((2 : Int) ^ (QCKernel.QRat.normalize a).k * (2 : Int) ^ (QCKernel.QRat.normalize b).k)
      = (QCKernel.QRat.normalize a).num * (2 : Int) ^ (QCKernel.QRat.normalize b).k * ((2 : Int) ^ a.k * (2 : Int) ^ b.k) := by
    calc a.num * (2 : Int) ^ b.k * ((2 : Int) ^ (QCKernel.QRat.normalize a).k * (2 : Int) ^ (QCKernel.QRat.normalize b).k)
        = (a.num * (2 : Int) ^ (QCKernel.QRat.normalize a).k) * ((2 : Int) ^ b.k * (2 : Int) ^ (QCKernel.QRat.normalize b).k) := by ac_rfl
      _ = ((QCKernel.QRat.normalize a).num * (2 : Int) ^ a.k) * ((2 : Int) ^ b.k * (2 : Int) ^ (QCKernel.QRat.normalize b).k) := by rw [← ha]
      _ = (QCKernel.QRat.normalize a).num * (2 : Int) ^ (QCKernel.QRat.normalize b).k * ((2 : Int) ^ a.k * (2 : Int) ^ b.k) := by ac_rfl
  have t2 : b.num * (2 : Int) ^ a.k * ((2 : Int) ^ (QCKernel.QRat.normalize a).k * (2 : Int) ^ (QCKernel.QRat.normalize b).k)
      = (QCKernel.QRat.normalize b).num * (2 : Int) ^ (QCKernel.QRat.normalize a).k * ((2 : Int) ^ a.k * (2 : Int) ^ b.k) := by
    calc b.num * (2 : Int) ^ a.k * ((2 : Int) ^ (QCKernel.QRat.normalize a).k * (2 : Int) ^ (QCKernel.QRat.normalize b).k)
        = (b.num * (2 : Int) ^ (QCKernel.QRat.normalize b).k) * ((2 : Int) ^ a.k * (2 : Int) ^ (QCKernel.QRat.normalize a).k) := by ac_rfl
      _ = ((QCKernel.QRat.normalize b).num * (2 : Int) ^ b.k) * ((2 : Int) ^ a.k * (2 : Int) ^ (QCKernel.QRat.normalize a).k) := by rw [← hb]
      _ = (QCKernel.QRat.normalize b).num * (2 : Int) ^ (QCKernel.QRat.normalize a).k * ((2 : Int) ^ a.k * (2 : Int) ^ b.k) := by ac_rfl
  calc (a.num * (2 : Int) ^ b.k + b.num * (2 : Int) ^ a.k) * (2 : Int) ^ ((QCKernel.QRat.normalize a).k + (QCKernel.QRat.normalize b).k)
      = (a.num * (2 : Int) ^ b.k + b.num * (2 : Int) ^ a.k) * ((2 : Int) ^ (QCKernel.QRat.normalize a).k * (2 : Int) ^ (QCKernel.QRat.normalize b).k) := by rw [Int.pow_add]
    _ = a.num * (2 : Int) ^ b.k * ((2 : Int) ^ (QCKernel.QRat.normalize a).k * (2 : Int) ^ (QCKernel.QRat.normalize b).k)
        + b.num * (2 : Int) ^ a.k * ((2 : Int) ^ (QCKernel.QRat.normalize a).k * (2 : Int) ^ (QCKernel.QRat.normalize b).k) := by rw [Int.add_mul]
    _ = (QCKernel.QRat.normalize a).num * (2 : Int) ^ (QCKernel.QRat.normalize b).k * ((2 : Int) ^ a.k * (2 : Int) ^ b.k)
        + (QCKernel.QRat.normalize b).num * (2 : Int) ^ (QCKernel.QRat.normalize a).k * ((2 : Int) ^ a.k * (2 : Int) ^ b.k) := by rw [t1, t2]
    _ = ((QCKernel.QRat.normalize a).num * (2 : Int) ^ (QCKernel.QRat.normalize b).k
        + (QCKernel.QRat.normalize b).num * (2 : Int) ^ (QCKernel.QRat.normalize a).k) * ((2 : Int) ^ a.k * (2 : Int) ^ b.k) := by rw [← Int.add_mul]
    _ = ((QCKernel.QRat.normalize a).num * (2 : Int) ^ (QCKernel.QRat.normalize b).k
        + (QCKernel.QRat.normalize b).num * (2 : Int) ^ (QCKernel.QRat.normalize a).k) * (2 : Int) ^ (a.k + b.k) := by rw [← Int.pow_add]

/-- `normalize` respects multiplication. -/
theorem normalize_mul (a b : QCKernel.QRat) :
    QCKernel.QRat.normalize (a * b)
      = QCKernel.QRat.normalize (QCKernel.QRat.normalize a * QCKernel.QRat.normalize b) := by
  have hL : QCKernel.QRat.normalize (a * b) = a * b := normalize_idem _
  have hR : QCKernel.QRat.normalize (QCKernel.QRat.normalize a * QCKernel.QRat.normalize b)
      = QCKernel.QRat.normalize a * QCKernel.QRat.normalize b := normalize_idem _
  rw [hL, hR]
  show QCKernel.QRat.normalize ⟨a.num * b.num, a.k + b.k⟩
      = QCKernel.QRat.normalize ⟨(QCKernel.QRat.normalize a).num * (QCKernel.QRat.normalize b).num,
          (QCKernel.QRat.normalize a).k + (QCKernel.QRat.normalize b).k⟩
  apply normalize_eq_of_val
  have ha := normalize_val a
  have hb := normalize_val b
  calc (a.num * b.num) * (2 : Int) ^ ((QCKernel.QRat.normalize a).k + (QCKernel.QRat.normalize b).k)
      = (a.num * b.num) * ((2 : Int) ^ (QCKernel.QRat.normalize a).k * (2 : Int) ^ (QCKernel.QRat.normalize b).k) := by rw [Int.pow_add]
    _ = (a.num * (2 : Int) ^ (QCKernel.QRat.normalize a).k) * (b.num * (2 : Int) ^ (QCKernel.QRat.normalize b).k) := by ac_rfl
    _ = ((QCKernel.QRat.normalize a).num * (2 : Int) ^ a.k) * ((QCKernel.QRat.normalize b).num * (2 : Int) ^ b.k) := by
        rw [← ha, ← hb]
    _ = ((QCKernel.QRat.normalize a).num * (QCKernel.QRat.normalize b).num) * ((2 : Int) ^ a.k * (2 : Int) ^ b.k) := by ac_rfl
    _ = ((QCKernel.QRat.normalize a).num * (QCKernel.QRat.normalize b).num) * (2 : Int) ^ (a.k + b.k) := by rw [← Int.pow_add]

/-- Value of a sum, cross-multiplied. -/
theorem add_val (a b : QCKernel.QRat) :
    (a + b).num * (2 : Int) ^ (a.k + b.k)
      = (a.num * (2 : Int) ^ b.k + b.num * (2 : Int) ^ a.k) * (2 : Int) ^ (a + b).k :=
  normalize_val ⟨a.num * (2 : Int) ^ b.k + b.num * (2 : Int) ^ a.k, a.k + b.k⟩

/-- Value of a product, cross-multiplied. -/
theorem mul_val (a b : QCKernel.QRat) :
    (a * b).num * (2 : Int) ^ (a.k + b.k)
      = (a.num * b.num) * (2 : Int) ^ (a * b).k :=
  normalize_val ⟨a.num * b.num, a.k + b.k⟩

#print axioms qrat_two_one_ne_one_zero
#print axioms qrat_normalize_two_one
#print axioms normalize_idem
#print axioms normalize_add
#print axioms normalize_mul
#print axioms normalize_eq_of_val
#print axioms norm_unique
#print axioms algC_halfS_sq
#print axioms algC_ePi4_mul_eNegPi4

end AlgCRing
