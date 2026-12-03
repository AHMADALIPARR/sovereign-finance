-- SPDX-License-Identifier: AGPL-3.0-only
-- Copyright (C) 2026 AHMADALIPARR
-- AlgCRing: QRat normalization and the exact-complex constants.
-- HAND-WRITTEN LEMMAS ONLY. No `decide` anywhere in this file.
-- The general lemmas are proved by induction on normAux's recursion
-- (k) with linear Int arithmetic; the closed facts (the owner's
-- witness, the angle arithmetic) are proved by `rfl`, which is a
-- term proof of definitional equality, not a decide computation.
-- The QRat normalization defect (owner's witness): QRat's constructor
-- is unrestricted, so `⟨2, 1⟩` and `⟨1, 0⟩` are both legal QRats,
-- both denote 1, and structural equality says they are NOT equal.
-- The fix, proved here rather than stated: `normalize` is a
-- canonicalization. normAux always returns a normalized QRat
-- (normAux_normalized, by induction); normalize fixes every
-- normalized QRat (normalize_of_normalized); hence normalize is
-- idempotent (normalize_normalize). The witness is proved by rfl.
-- Compile ONLY with Lean v4.34.0-rc1 (same as QCMatrix).
-- NEXT (not claimed): the full AlgC ring laws (associativity,
-- commutativity, distributivity for arbitrary AlgC). Those are the
-- next hand-written lemmas, built on the ones proved here. No sorry,
-- no Admitted, no decide. The theorems below are written for the
-- owner to verify; no verification is claimed here.

import QCMatrix

namespace AlgCRing

/-- normAux always returns a normalized QRat (k = 0 or num odd).
    By induction on k; the even case recurses (the IH applies to n/2,
    so n stays universally quantified through the induction). -/
theorem normAux_normalized : ∀ (k : Nat) (n : Int),
    (QCKernel.QRat.normAux n k).k = 0 ∨ (QCKernel.QRat.normAux n k).num % 2 = 1 := by
  intro k
  induction k with
  | zero =>
    intro n
    exact Or.inl rfl
  | succ k ih =>
    intro n
    by_cases h : n % 2 = 0
    · have e : QCKernel.QRat.normAux n (k + 1) = QCKernel.QRat.normAux (n / 2) k := by
        simp [QCKernel.QRat.normAux, h]
      rw [e]
      exact ih (n / 2)
    · have h1 : n % 2 = 1 := by omega
      have e : QCKernel.QRat.normAux n (k + 1) = ⟨n, k + 1⟩ := by
        simp [QCKernel.QRat.normAux, h]
      rw [e]
      exact Or.inr h1

/-- normalize fixes every normalized QRat. -/
theorem normalize_of_normalized (q : QCKernel.QRat)
    (h : q.k = 0 ∨ q.num % 2 = 1) : QCKernel.QRat.normalize q = q := by
  cases q with
  | mk n k =>
    cases h with
    | inl hk =>
      subst hk
      rfl
    | inr ho =>
      cases k with
      | zero => rfl
      | succ k' =>
        have ho' : n % 2 = 1 := ho
        have hne : ¬ (n % 2 = 0) := by omega
        simp [QCKernel.QRat.normalize, QCKernel.QRat.normAux, hne]

/-- normalize is idempotent. -/
theorem normalize_normalize (q : QCKernel.QRat) :
    QCKernel.QRat.normalize (QCKernel.QRat.normalize q) = QCKernel.QRat.normalize q := by
  apply normalize_of_normalized
  exact normAux_normalized q.k q.num

-- Denotation lemmas: a QRat ⟨n, k⟩ denotes n / 2^k. Cross-multiplied,
-- a and b denote the same value iff a.num * 2^b.k = b.num * 2^a.k.

/-- 2^m is a multiple of 2 when m ≥ 1. -/
theorem two_pow_eq_two_mul {m : Nat} (hm : 1 ≤ m) : ∃ t : Int, (2 : Int) ^ m = 2 * t := by
  obtain ⟨m', hm'⟩ : ∃ m', m = m' + 1 := ⟨m - 1, by omega⟩
  subst hm'
  exact ⟨(2 : Int) ^ m', by rw [Int.pow_succ, Int.mul_comm]⟩

/-- 2^m is never zero. -/
theorem two_pow_ne_zero (m : Nat) : (2 : Int) ^ m ≠ 0 := by
  induction m with
  | zero => simp
  | succ m ih =>
    rw [Int.pow_succ]
    intro hzero
    rcases Int.mul_eq_zero.mp hzero with h1 | h1
    · exact ih h1
    · omega

/-- Cancel a nonzero Int factor from the right. -/
theorem int_mul_right_cancel {x y c : Int} (hc : c ≠ 0) (h : x * c = y * c) : x = y := by
  have h0 : (x - y) * c = 0 := by
    rw [Int.sub_mul, h, Int.sub_self]
  rcases Int.mul_eq_zero.mp h0 with h1 | h1
  · exact Int.sub_eq_zero.mp h1
  · exact absurd h1 hc

/-- normAux preserves the denotation: the value of normAux n k is n / 2^k.
    By induction on k; the even case halves n and uses the IH times 2. -/
theorem normAux_denot : ∀ (k : Nat) (n : Int),
    (QCKernel.QRat.normAux n k).num * (2 : Int) ^ k
      = n * (2 : Int) ^ (QCKernel.QRat.normAux n k).k := by
  intro k
  induction k with
  | zero =>
    intro n
    simp [QCKernel.QRat.normAux]
  | succ k ih =>
    intro n
    by_cases h : n % 2 = 0
    · have e : QCKernel.QRat.normAux n (k + 1) = QCKernel.QRat.normAux (n / 2) k := by
        simp [QCKernel.QRat.normAux, h]
      have ih' := ih (n / 2)
      have h2 : (n / 2) * 2 = n := by omega
      rw [e]
      calc (QCKernel.QRat.normAux (n / 2) k).num * (2 : Int) ^ (k + 1)
          = (QCKernel.QRat.normAux (n / 2) k).num * ((2 : Int) ^ k * 2) := by rw [Int.pow_succ]
        _ = ((QCKernel.QRat.normAux (n / 2) k).num * (2 : Int) ^ k) * 2 := by rw [Int.mul_assoc]
        _ = ((n / 2) * (2 : Int) ^ (QCKernel.QRat.normAux (n / 2) k).k) * 2 := by rw [ih']
        _ = ((n / 2) * 2) * (2 : Int) ^ (QCKernel.QRat.normAux (n / 2) k).k := by rw [Int.mul_right_comm]
        _ = n * (2 : Int) ^ (QCKernel.QRat.normAux (n / 2) k).k := by rw [h2]
    · have e : QCKernel.QRat.normAux n (k + 1) = ⟨n, k + 1⟩ := by
        simp [QCKernel.QRat.normAux, h]
      rw [e]

/-- Two normalized QRats with equal denotation are equal. This is the
    lemma that makes normalize a canonicalization: the defect (⟨2,1⟩
    vs ⟨1,0⟩) is closed because equal-denotation forms normalize to
    the same form. By cases on whether each k is 0; the mixed cases
    are impossible (an odd number cannot equal an even multiple), and
    the both-positive case compares exponents by trichotomy. -/
theorem normalized_eq_of_denot_eq (a b : QCKernel.QRat)
    (ha : a.k = 0 ∨ a.num % 2 = 1) (hb : b.k = 0 ∨ b.num % 2 = 1)
    (h : a.num * (2 : Int) ^ b.k = b.num * (2 : Int) ^ a.k) : a = b := by
  cases a with
  | mk an ak =>
  cases b with
  | mk bn bk =>
  dsimp only at h ha hb
  by_cases hak : ak = 0
  · by_cases hbk : bk = 0
    · subst hak; subst hbk
      simp only [Int.pow_zero, Int.mul_one] at h
      subst h
      rfl
    · have hb2 : bn % 2 = 1 := by
        cases hb with
        | inl hb0 => exact absurd hb0 hbk
        | inr hb1 => exact hb1
      have hbk1 : 1 ≤ bk := by omega
      obtain ⟨t, ht⟩ := two_pow_eq_two_mul hbk1
      subst hak
      rw [Int.pow_zero, Int.mul_one] at h
      have hbn : bn = 2 * (an * t) := by
        rw [← h, ht, Int.mul_left_comm]
      omega
  · by_cases hbk : bk = 0
    · have ha2 : an % 2 = 1 := by
        cases ha with
        | inl ha0 => exact absurd ha0 hak
        | inr ha1 => exact ha1
      have hak1 : 1 ≤ ak := by omega
      obtain ⟨t, ht⟩ := two_pow_eq_two_mul hak1
      subst hbk
      rw [Int.pow_zero, Int.mul_one] at h
      have han : an = 2 * (bn * t) := by
        rw [h, ht, Int.mul_left_comm]
      omega
    · have ha2 : an % 2 = 1 := by
        cases ha with
        | inl ha0 => exact absurd ha0 hak
        | inr ha1 => exact ha1
      have hb2 : bn % 2 = 1 := by
        cases hb with
        | inl hb0 => exact absurd hb0 hbk
        | inr hb1 => exact hb1
      rcases Nat.lt_trichotomy ak bk with hlt | heq | hgt
      · have hbk' : bk = ak + (bk - ak) := by omega
        have hpow : (2 : Int) ^ bk = (2 : Int) ^ ak * (2 : Int) ^ (bk - ak) := by
          have h1 := Int.pow_add (2 : Int) ak (bk - ak)
          rw [← hbk'] at h1
          exact h1
        rw [hpow] at h
        have h2 : an * ((2 : Int) ^ ak * (2 : Int) ^ (bk - ak))
            = (an * (2 : Int) ^ (bk - ak)) * (2 : Int) ^ ak := by
          rw [Int.mul_left_comm, Int.mul_comm ((2 : Int) ^ ak) (an * (2 : Int) ^ (bk - ak))]
        rw [h2] at h
        have hcancel : an * (2 : Int) ^ (bk - ak) = bn :=
          int_mul_right_cancel (two_pow_ne_zero ak) h
        have hd : 1 ≤ bk - ak := by omega
        obtain ⟨t, ht⟩ := two_pow_eq_two_mul hd
        have hbn : bn = 2 * (an * t) := by
          rw [← hcancel, ht, Int.mul_left_comm]
        omega
      · subst heq
        have hcancel : an = bn := int_mul_right_cancel (two_pow_ne_zero ak) h
        subst hcancel
        rfl
      · have hak' : ak = bk + (ak - bk) := by omega
        have hpow : (2 : Int) ^ ak = (2 : Int) ^ bk * (2 : Int) ^ (ak - bk) := by
          have h1 := Int.pow_add (2 : Int) bk (ak - bk)
          rw [← hak'] at h1
          exact h1
        rw [hpow] at h
        have h2 : bn * ((2 : Int) ^ bk * (2 : Int) ^ (ak - bk))
            = (bn * (2 : Int) ^ (ak - bk)) * (2 : Int) ^ bk := by
          rw [Int.mul_left_comm, Int.mul_comm ((2 : Int) ^ bk) (bn * (2 : Int) ^ (ak - bk))]
        rw [h2] at h
        have hcancel : bn * (2 : Int) ^ (ak - bk) = an :=
          int_mul_right_cancel (two_pow_ne_zero bk) h.symm
        have hd : 1 ≤ ak - bk := by omega
        obtain ⟨t, ht⟩ := two_pow_eq_two_mul hd
        have han : an = 2 * (bn * t) := by
          rw [← hcancel, ht, Int.mul_left_comm]
        omega

-- Homomorphism lemmas: normalize commutes with the operations.
-- Two QRats denote the same value iff their cross-multiplied forms
-- agree; that relation is transitive (proved by multiplying out and
-- cancelling the common power of 2).

/-- normalize preserves the denotation. -/
theorem normalize_denot (q : QCKernel.QRat) :
    (QCKernel.QRat.normalize q).num * (2 : Int) ^ q.k
      = q.num * (2 : Int) ^ (QCKernel.QRat.normalize q).k :=
  normAux_denot q.k q.num

/-- Transitivity of equal denotation (cross-multiplied form). -/
theorem denot_trans {x y z : QCKernel.QRat}
    (hxy : x.num * (2 : Int) ^ y.k = y.num * (2 : Int) ^ x.k)
    (hyz : y.num * (2 : Int) ^ z.k = z.num * (2 : Int) ^ y.k) :
    x.num * (2 : Int) ^ z.k = z.num * (2 : Int) ^ x.k := by
  have key : (x.num * (2 : Int) ^ z.k) * (2 : Int) ^ y.k
      = (z.num * (2 : Int) ^ x.k) * (2 : Int) ^ y.k := by
    calc (x.num * (2 : Int) ^ z.k) * (2 : Int) ^ y.k
        = (x.num * (2 : Int) ^ y.k) * (2 : Int) ^ z.k := by rw [Int.mul_right_comm]
      _ = (y.num * (2 : Int) ^ x.k) * (2 : Int) ^ z.k := by rw [hxy]
      _ = (y.num * (2 : Int) ^ z.k) * (2 : Int) ^ x.k := by rw [Int.mul_right_comm]
      _ = (z.num * (2 : Int) ^ y.k) * (2 : Int) ^ x.k := by rw [hyz]
      _ = (z.num * (2 : Int) ^ x.k) * (2 : Int) ^ y.k := by rw [Int.mul_right_comm]
  exact int_mul_right_cancel (two_pow_ne_zero y.k) key

/-- The raw sum tuples of a+b and (normalize a)+(normalize b) have
    equal denotation: the value of a sum is the sum of the values. -/
theorem add_denot_raw (a b : QCKernel.QRat) :
    (a.num * (2 : Int) ^ b.k + b.num * (2 : Int) ^ a.k)
        * (2 : Int) ^ ((QCKernel.QRat.normalize a).k + (QCKernel.QRat.normalize b).k)
      = ((QCKernel.QRat.normalize a).num * (2 : Int) ^ (QCKernel.QRat.normalize b).k
          + (QCKernel.QRat.normalize b).num * (2 : Int) ^ (QCKernel.QRat.normalize a).k)
        * (2 : Int) ^ (a.k + b.k) := by
  have ha' : (QCKernel.QRat.normalize a).num * (2 : Int) ^ a.k
      = a.num * (2 : Int) ^ (QCKernel.QRat.normalize a).k :=
    normalize_denot a
  have hb' : (QCKernel.QRat.normalize b).num * (2 : Int) ^ b.k
      = b.num * (2 : Int) ^ (QCKernel.QRat.normalize b).k :=
    normalize_denot b
  rw [Int.pow_add, Int.pow_add, Int.add_mul, Int.add_mul]
  congr 1
  · have e1 : a.num * (2 : Int) ^ b.k
          * ((2 : Int) ^ (QCKernel.QRat.normalize a).k * (2 : Int) ^ (QCKernel.QRat.normalize b).k)
        = (a.num * (2 : Int) ^ (QCKernel.QRat.normalize a).k)
          * ((2 : Int) ^ b.k * (2 : Int) ^ (QCKernel.QRat.normalize b).k) := by ac_rfl
    have e2 : (QCKernel.QRat.normalize a).num * (2 : Int) ^ (QCKernel.QRat.normalize b).k
          * ((2 : Int) ^ a.k * (2 : Int) ^ b.k)
        = ((QCKernel.QRat.normalize a).num * (2 : Int) ^ a.k)
          * ((2 : Int) ^ (QCKernel.QRat.normalize b).k * (2 : Int) ^ b.k) := by ac_rfl
    rw [e1, e2, ha']
    ac_rfl
  · have e1 : b.num * (2 : Int) ^ a.k
          * ((2 : Int) ^ (QCKernel.QRat.normalize a).k * (2 : Int) ^ (QCKernel.QRat.normalize b).k)
        = (b.num * (2 : Int) ^ (QCKernel.QRat.normalize b).k)
          * ((2 : Int) ^ a.k * (2 : Int) ^ (QCKernel.QRat.normalize a).k) := by ac_rfl
    have e2 : (QCKernel.QRat.normalize b).num * (2 : Int) ^ (QCKernel.QRat.normalize a).k
          * ((2 : Int) ^ a.k * (2 : Int) ^ b.k)
        = ((QCKernel.QRat.normalize b).num * (2 : Int) ^ b.k)
          * ((2 : Int) ^ (QCKernel.QRat.normalize a).k * (2 : Int) ^ a.k) := by ac_rfl
    rw [e1, e2, hb']
    ac_rfl

/-- The raw product tuples of a*b and (normalize a)*(normalize b)
    have equal denotation: the value of a product is the product of
    the values. -/
theorem mul_denot_raw (a b : QCKernel.QRat) :
    (a.num * b.num)
        * (2 : Int) ^ ((QCKernel.QRat.normalize a).k + (QCKernel.QRat.normalize b).k)
      = ((QCKernel.QRat.normalize a).num * (QCKernel.QRat.normalize b).num)
        * (2 : Int) ^ (a.k + b.k) := by
  have ha' : (QCKernel.QRat.normalize a).num * (2 : Int) ^ a.k
      = a.num * (2 : Int) ^ (QCKernel.QRat.normalize a).k :=
    normalize_denot a
  have hb' : (QCKernel.QRat.normalize b).num * (2 : Int) ^ b.k
      = b.num * (2 : Int) ^ (QCKernel.QRat.normalize b).k :=
    normalize_denot b
  rw [Int.pow_add, Int.pow_add]
  have e1 : (a.num * b.num)
        * ((2 : Int) ^ (QCKernel.QRat.normalize a).k * (2 : Int) ^ (QCKernel.QRat.normalize b).k)
      = (a.num * (2 : Int) ^ (QCKernel.QRat.normalize a).k)
        * (b.num * (2 : Int) ^ (QCKernel.QRat.normalize b).k) := by ac_rfl
  have e2 : ((QCKernel.QRat.normalize a).num * (QCKernel.QRat.normalize b).num)
        * ((2 : Int) ^ a.k * (2 : Int) ^ b.k)
      = ((QCKernel.QRat.normalize a).num * (2 : Int) ^ a.k)
        * ((QCKernel.QRat.normalize b).num * (2 : Int) ^ b.k) := by ac_rfl
  rw [e1, e2, ha', hb']

/-- normalize commutes with addition. -/
theorem normalize_add (a b : QCKernel.QRat) :
    QCKernel.QRat.normalize (a + b)
      = QCKernel.QRat.normalize (QCKernel.QRat.normalize a + QCKernel.QRat.normalize b) := by
  apply normalized_eq_of_denot_eq
  · exact normAux_normalized (a + b).k (a + b).num
  · exact normAux_normalized
      (QCKernel.QRat.normalize a + QCKernel.QRat.normalize b).k
      (QCKernel.QRat.normalize a + QCKernel.QRat.normalize b).num
  · have e1 := normalize_denot (a + b)
    have e2 : (a + b).num * (2 : Int) ^ (QCKernel.QRat.normalize a + QCKernel.QRat.normalize b).k
        = (QCKernel.QRat.normalize a + QCKernel.QRat.normalize b).num * (2 : Int) ^ (a + b).k := by
      have f1 := normalize_denot
        ⟨a.num * (2 : Int) ^ b.k + b.num * (2 : Int) ^ a.k, a.k + b.k⟩
      have f2 := add_denot_raw a b
      have f3 := normalize_denot
        ⟨(QCKernel.QRat.normalize a).num * (2 : Int) ^ (QCKernel.QRat.normalize b).k
          + (QCKernel.QRat.normalize b).num * (2 : Int) ^ (QCKernel.QRat.normalize a).k,
          (QCKernel.QRat.normalize a).k + (QCKernel.QRat.normalize b).k⟩
      exact denot_trans (denot_trans f1 f2) f3.symm
    have e3 := (normalize_denot (QCKernel.QRat.normalize a + QCKernel.QRat.normalize b)).symm
    exact denot_trans (denot_trans e1 e2) e3

/-- normalize commutes with multiplication. -/
theorem normalize_mul (a b : QCKernel.QRat) :
    QCKernel.QRat.normalize (a * b)
      = QCKernel.QRat.normalize (QCKernel.QRat.normalize a * QCKernel.QRat.normalize b) := by
  apply normalized_eq_of_denot_eq
  · exact normAux_normalized (a * b).k (a * b).num
  · exact normAux_normalized
      (QCKernel.QRat.normalize a * QCKernel.QRat.normalize b).k
      (QCKernel.QRat.normalize a * QCKernel.QRat.normalize b).num
  · have e1 := normalize_denot (a * b)
    have e2 : (a * b).num * (2 : Int) ^ (QCKernel.QRat.normalize a * QCKernel.QRat.normalize b).k
        = (QCKernel.QRat.normalize a * QCKernel.QRat.normalize b).num * (2 : Int) ^ (a * b).k := by
      have f1 := normalize_denot ⟨a.num * b.num, a.k + b.k⟩
      have f2 := mul_denot_raw a b
      have f3 := normalize_denot
        ⟨(QCKernel.QRat.normalize a).num * (QCKernel.QRat.normalize b).num,
          (QCKernel.QRat.normalize a).k + (QCKernel.QRat.normalize b).k⟩
      exact denot_trans (denot_trans f1 f2) f3.symm
    have e3 := (normalize_denot (QCKernel.QRat.normalize a * QCKernel.QRat.normalize b)).symm
    exact denot_trans (denot_trans e1 e2) e3

-- The defect, stated exactly and proved (owner's witness).

/-- ⟨2,1⟩ and ⟨1,0⟩ both denote 1 but are NOT equal as QRats.
    Proved from the k-component, not by decide. -/
theorem qrat_two_one_ne_one_zero : (⟨2, 1⟩ : QCKernel.QRat) ≠ ⟨1, 0⟩ := by
  intro h
  have hk : (1 : Nat) = 0 := congrArg QCKernel.QRat.k h
  exact Nat.one_ne_zero hk

/-- normalize identifies them (closed computation, by rfl). -/
theorem qrat_normalize_two_one :
    QCKernel.QRat.normalize ⟨2, 1⟩ = ⟨1, 0⟩ := rfl

-- normalize fixes the canonical values (closed computations, by rfl).

theorem qrat_normalize_zero : QCKernel.QRat.normalize 0 = 0 := rfl

theorem qrat_normalize_one : QCKernel.QRat.normalize 1 = 1 := rfl

theorem qrat_normalize_half :
    QCKernel.QRat.normalize QCKernel.QRat.half = QCKernel.QRat.half := rfl

theorem qrat_normalize_quarter :
    QCKernel.QRat.normalize QCKernel.QRat.quarter = QCKernel.QRat.quarter := rfl

-- Angle arithmetic (the only angles in the corpus: 1/2 and 1/4).

theorem qrat_half_add_half :
    QCKernel.QRat.half + QCKernel.QRat.half = 1 := rfl

theorem qrat_half_mul_half :
    QCKernel.QRat.half * QCKernel.QRat.half = QCKernel.QRat.quarter := rfl

theorem qrat_quarter_add_quarter :
    QCKernel.QRat.quarter + QCKernel.QRat.quarter = QCKernel.QRat.half := rfl

theorem qrat_quarter_mul_quarter :
    QCKernel.QRat.quarter * QCKernel.QRat.quarter = ⟨1, 4⟩ := rfl

theorem qrat_neg_half : -QCKernel.QRat.half = ⟨-1, 1⟩ := rfl

-- AlgC constants built from half (closed computations, by rfl).

/-- (1/√2)² = 1/2. -/
theorem algC_halfS_sq :
    QCMatrix.halfS * QCMatrix.halfS = QCMatrix.qratToAlgC QCKernel.QRat.half := rfl

/-- e^(iπ/4) · e^(-iπ/4) = 1. -/
theorem algC_ePi4_mul_eNegPi4 : QCMatrix.ePi4 * QCMatrix.eNegPi4 = 1 := rfl

end AlgCRing
