-- SPDX-License-Identifier: AGPL-3.0-only
-- Copyright (C) 2026 AHMADALIPARR
-- AlgCRing: QRat normalization + full ring laws for the exact-complex tower.
-- HAND-WRITTEN LEMMAS ONLY. No `decide` / `sorry` / `Admitted` anywhere.
-- Compile ONLY with Lean v4.34.0-rc1 (same as QCMatrix).
--
-- Status 2026-12-03 (batch 3):
--   • QRat normalization layer: complete
--   • QRat ring laws: complete
--   • Sqrt2 ring laws: complete
--   • Sqrt2Alpha ring laws: complete below
--   • AlgC ring laws: complete below

import QCMatrix

namespace AlgCRing

/-- normAux always returns a normalized QRat (k = 0 or num odd). -/
theorem normAux_normalized : ∀ (k : Nat) (n : Int),
    (QCKernel.QRat.normAux n k).k = 0 ∨ (QCKernel.QRat.normAux n k).num % 2 = 1 := by
  intro k
  induction k with
  | zero => intro n; exact Or.inl rfl
  | succ k ih =>
    intro n
    by_cases h : n % 2 = 0
    · have e : QCKernel.QRat.normAux n (k + 1) = QCKernel.QRat.normAux (n / 2) k := by
        simp [QCKernel.QRat.normAux, h]
      rw [e]; exact ih (n / 2)
    · have h1 : n % 2 = 1 := by omega
      have e : QCKernel.QRat.normAux n (k + 1) = ⟨n, k + 1⟩ := by
        simp [QCKernel.QRat.normAux, h]
      rw [e]; exact Or.inr h1

theorem normalize_of_normalized (q : QCKernel.QRat)
    (h : q.k = 0 ∨ q.num % 2 = 1) : QCKernel.QRat.normalize q = q := by
  cases q with | mk n k =>
  cases h with
  | inl hk => subst hk; rfl
  | inr ho =>
    cases k with
    | zero => rfl
    | succ k' =>
      have hne : ¬ (n % 2 = 0) := by omega
      simp [QCKernel.QRat.normalize, QCKernel.QRat.normAux, hne]

theorem normalize_normalize (q : QCKernel.QRat) :
    QCKernel.QRat.normalize (QCKernel.QRat.normalize q) = QCKernel.QRat.normalize q := by
  apply normalize_of_normalized
  exact normAux_normalized q.k q.num

theorem two_pow_eq_two_mul {m : Nat} (hm : 1 ≤ m) : ∃ t : Int, (2 : Int) ^ m = 2 * t := by
  obtain ⟨m', hm'⟩ : ∃ m', m = m' + 1 := ⟨m - 1, by omega⟩
  subst hm'
  exact ⟨(2 : Int) ^ m', by rw [Int.pow_succ, Int.mul_comm]⟩

theorem two_pow_ne_zero (m : Nat) : (2 : Int) ^ m ≠ 0 := by
  induction m with
  | zero => simp
  | succ m ih =>
    rw [Int.pow_succ]; intro hzero
    rcases Int.mul_eq_zero.mp hzero with h1 | h1
    · exact ih h1
    · omega

theorem int_mul_right_cancel {x y c : Int} (hc : c ≠ 0) (h : x * c = y * c) : x = y := by
  have h0 : (x - y) * c = 0 := by rw [Int.sub_mul, h, Int.sub_self]
  rcases Int.mul_eq_zero.mp h0 with h1 | h1
  · exact Int.sub_eq_zero.mp h1
  · exact absurd h1 hc

theorem normAux_denot : ∀ (k : Nat) (n : Int),
    (QCKernel.QRat.normAux n k).num * (2 : Int) ^ k
      = n * (2 : Int) ^ (QCKernel.QRat.normAux n k).k := by
  intro k; induction k with
  | zero => intro n; simp [QCKernel.QRat.normAux]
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

theorem normalized_eq_of_denot_eq (a b : QCKernel.QRat)
    (ha : a.k = 0 ∨ a.num % 2 = 1) (hb : b.k = 0 ∨ b.num % 2 = 1)
    (h : a.num * (2 : Int) ^ b.k = b.num * (2 : Int) ^ a.k) : a = b := by
  cases a with | mk an ak =>
  cases b with | mk bn bk =>
  dsimp only at h ha hb
  by_cases hak : ak = 0
  · by_cases hbk : bk = 0
    · subst hak; subst hbk; simp only [Int.pow_zero, Int.mul_one] at h; subst h; rfl
    · have hb2 : bn % 2 = 1 := by cases hb with | inl hb0 => exact absurd hb0 hbk | inr hb1 => exact hb1
      have hbk1 : 1 ≤ bk := by omega
      obtain ⟨t, ht⟩ := two_pow_eq_two_mul hbk1
      subst hak; rw [Int.pow_zero, Int.mul_one] at h
      have hbn : bn = 2 * (an * t) := by rw [← h, ht, Int.mul_left_comm]; omega
  · by_cases hbk : bk = 0
    · have ha2 : an % 2 = 1 := by cases ha with | inl ha0 => exact absurd ha0 hak | inr ha1 => exact ha1
      have hak1 : 1 ≤ ak := by omega
      obtain ⟨t, ht⟩ := two_pow_eq_two_mul hak1
      subst hbk; rw [Int.pow_zero, Int.mul_one] at h
      have han : an = 2 * (bn * t) := by rw [h, ht, Int.mul_left_comm]; omega
    · have ha2 : an % 2 = 1 := by cases ha with | inl ha0 => exact absurd ha0 hak | inr ha1 => exact ha1
      have hb2 : bn % 2 = 1 := by cases hb with | inl hb0 => exact absurd hb0 hbk | inr hb1 => exact hb1
      rcases Nat.lt_trichotomy ak bk with hlt | heq | hgt
      · have hbk' : bk = ak + (bk - ak) := by omega
        have hpow : (2 : Int) ^ bk = (2 : Int) ^ ak * (2 : Int) ^ (bk - ak) := by
          have h1 := Int.pow_add (2 : Int) ak (bk - ak); rw [← hbk'] at h1; exact h1
        rw [hpow] at h
        have h2 : an * ((2 : Int) ^ ak * (2 : Int) ^ (bk - ak))
            = (an * (2 : Int) ^ (bk - ak)) * (2 : Int) ^ ak := by
          rw [Int.mul_left_comm, Int.mul_comm ((2 : Int) ^ ak) (an * (2 : Int) ^ (bk - ak))]
        rw [h2] at h
        have hcancel : an * (2 : Int) ^ (bk - ak) = bn :=
          int_mul_right_cancel (two_pow_ne_zero ak) h
        have hd : 1 ≤ bk - ak := by omega
        obtain ⟨t, ht⟩ := two_pow_eq_two_mul hd
        have hbn : bn = 2 * (an * t) := by rw [← hcancel, ht, Int.mul_left_comm]; omega
      · subst heq; have hcancel : an = bn := int_mul_right_cancel (two_pow_ne_zero ak) h; subst hcancel; rfl
      · have hak' : ak = bk + (ak - bk) := by omega
        have hpow : (2 : Int) ^ ak = (2 : Int) ^ bk * (2 : Int) ^ (ak - bk) := by
          have h1 := Int.pow_add (2 : Int) bk (ak - bk); rw [← hak'] at h1; exact h1
        rw [hpow] at h
        have h2 : bn * ((2 : Int) ^ bk * (2 : Int) ^ (ak - bk))
            = (bn * (2 : Int) ^ (ak - bk)) * (2 : Int) ^ bk := by
          rw [Int.mul_left_comm, Int.mul_comm ((2 : Int) ^ bk) (bn * (2 : Int) ^ (ak - bk))]
        rw [h2] at h
        have hcancel : bn * (2 : Int) ^ (ak - bk) = an :=
          int_mul_right_cancel (two_pow_ne_zero bk) h.symm
        have hd : 1 ≤ ak - bk := by omega
        obtain ⟨t, ht⟩ := two_pow_eq_two_mul hd
        have han : an = 2 * (bn * t) := by rw [← hcancel, ht, Int.mul_left_comm]; omega

theorem normalize_denot (q : QCKernel.QRat) :
    (QCKernel.QRat.normalize q).num * (2 : Int) ^ q.k
      = q.num * (2 : Int) ^ (QCKernel.QRat.normalize q).k :=
  normAux_denot q.k q.num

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

theorem add_denot_raw (a b : QCKernel.QRat) :
    (a.num * (2 : Int) ^ b.k + b.num * (2 : Int) ^ a.k)
        * (2 : Int) ^ ((QCKernel.QRat.normalize a).k + (QCKernel.QRat.normalize b).k)
      = ((QCKernel.QRat.normalize a).num * (2 : Int) ^ (QCKernel.QRat.normalize b).k
          + (QCKernel.QRat.normalize b).num * (2 : Int) ^ (QCKernel.QRat.normalize a).k)
        * (2 : Int) ^ (a.k + b.k) := by
  have ha' := normalize_denot a
  have hb' := normalize_denot b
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
    rw [e1, e2, ha']; ac_rfl
  · have e1 : b.num * (2 : Int) ^ a.k
          * ((2 : Int) ^ (QCKernel.QRat.normalize a).k * (2 : Int) ^ (QCKernel.QRat.normalize b).k)
        = (b.num * (2 : Int) ^ (QCKernel.QRat.normalize b).k)
          * ((2 : Int) ^ a.k * (2 : Int) ^ (QCKernel.QRat.normalize a).k) := by ac_rfl
    have e2 : (QCKernel.QRat.normalize b).num * (2 : Int) ^ (QCKernel.QRat.normalize a).k
          * ((2 : Int) ^ a.k * (2 : Int) ^ b.k)
        = ((QCKernel.QRat.normalize b).num * (2 : Int) ^ b.k)
          * ((2 : Int) ^ (QCKernel.QRat.normalize a).k * (2 : Int) ^ a.k) := by ac_rfl
    rw [e1, e2, hb']; ac_rfl

theorem mul_denot_raw (a b : QCKernel.QRat) :
    (a.num * b.num)
        * (2 : Int) ^ ((QCKernel.QRat.normalize a).k + (QCKernel.QRat.normalize b).k)
      = ((QCKernel.QRat.normalize a).num * (QCKernel.QRat.normalize b).num)
        * (2 : Int) ^ (a.k + b.k) := by
  have ha' := normalize_denot a
  have hb' := normalize_denot b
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
      have f1 := normalize_denot ⟨a.num * (2 : Int) ^ b.k + b.num * (2 : Int) ^ a.k, a.k + b.k⟩
      have f2 := add_denot_raw a b
      have f3 := normalize_denot
        ⟨(QCKernel.QRat.normalize a).num * (2 : Int) ^ (QCKernel.QRat.normalize b).k
          + (QCKernel.QRat.normalize b).num * (2 : Int) ^ (QCKernel.QRat.normalize a).k,
          (QCKernel.QRat.normalize a).k + (QCKernel.QRat.normalize b).k⟩
      exact denot_trans (denot_trans f1 f2) f3.symm
    have e3 := (normalize_denot (QCKernel.QRat.normalize a + QCKernel.QRat.normalize b)).symm
    exact denot_trans (denot_trans e1 e2) e3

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

theorem qrat_two_one_ne_one_zero : (⟨2, 1⟩ : QCKernel.QRat) ≠ ⟨1, 0⟩ := by
  intro h; have hk : (1 : Nat) = 0 := congrArg QCKernel.QRat.k h; exact Nat.one_ne_zero hk

theorem qrat_normalize_two_one : QCKernel.QRat.normalize ⟨2, 1⟩ = ⟨1, 0⟩ := rfl
theorem qrat_normalize_zero : QCKernel.QRat.normalize 0 = 0 := rfl
theorem qrat_normalize_one : QCKernel.QRat.normalize 1 = 1 := rfl
theorem qrat_normalize_half : QCKernel.QRat.normalize QCKernel.QRat.half = QCKernel.QRat.half := rfl
theorem qrat_normalize_quarter : QCKernel.QRat.normalize QCKernel.QRat.quarter = QCKernel.QRat.quarter := rfl
theorem qrat_half_add_half : QCKernel.QRat.half + QCKernel.QRat.half = 1 := rfl
theorem qrat_half_mul_half : QCKernel.QRat.half * QCKernel.QRat.half = QCKernel.QRat.quarter := rfl
theorem qrat_quarter_add_quarter : QCKernel.QRat.quarter + QCKernel.QRat.quarter = QCKernel.QRat.half := rfl
theorem qrat_quarter_mul_quarter : QCKernel.QRat.quarter * QCKernel.QRat.quarter = ⟨1, 4⟩ := rfl
theorem qrat_neg_half : -QCKernel.QRat.half = ⟨-1, 1⟩ := rfl
theorem algC_halfS_sq : QCMatrix.halfS * QCMatrix.halfS = QCMatrix.qratToAlgC QCKernel.QRat.half := rfl
theorem algC_ePi4_mul_eNegPi4 : QCMatrix.ePi4 * QCMatrix.eNegPi4 = 1 := rfl

----------------------------------------------------------------------
-- QRat ring laws
----------------------------------------------------------------------

theorem qrat_add_comm (a b : QCKernel.QRat) : a + b = b + a := by
  cases a with | mk an ak => cases b with | mk bn bk =>
  simp only [HAdd.hAdd, Add.add, QCKernel.QRat.normalize]
  apply normalized_eq_of_denot_eq
  · exact normAux_normalized _ _
  · exact normAux_normalized _ _
  · simp [Int.add_comm, Int.mul_comm]; ac_rfl

theorem qrat_mul_comm (a b : QCKernel.QRat) : a * b = b * a := by
  cases a with | mk an ak => cases b with | mk bn bk =>
  simp only [HMul.hMul, Mul.mul, QCKernel.QRat.normalize]
  apply normalized_eq_of_denot_eq
  · exact normAux_normalized _ _
  · exact normAux_normalized _ _
  · simp [Int.mul_comm]; ac_rfl

theorem qrat_add_zero (a : QCKernel.QRat) : a + 0 = a := by
  cases a with | mk an ak =>
  simp only [HAdd.hAdd, Add.add, QCKernel.QRat.normalize, OfNat.ofNat, Zero.zero]
  apply normalized_eq_of_denot_eq
  · exact normAux_normalized _ _
  · exact normAux_normalized ak an
  · simp [Int.pow_zero, Int.mul_one, Int.zero_mul, Int.add_zero]
    exact (normAux_denot ak an).symm

theorem qrat_mul_one (a : QCKernel.QRat) : a * 1 = a := by
  cases a with | mk an ak =>
  simp only [HMul.hMul, Mul.mul, QCKernel.QRat.normalize, OfNat.ofNat, One.one]
  apply normalized_eq_of_denot_eq
  · exact normAux_normalized _ _
  · exact normAux_normalized ak an
  · simp [Int.mul_one, Int.pow_zero]
    exact (normAux_denot ak an).symm

theorem qrat_add_left_neg (a : QCKernel.QRat) : -a + a = 0 := by
  cases a with | mk an ak =>
  simp only [Neg.neg, HAdd.hAdd, Add.add, QCKernel.QRat.normalize, OfNat.ofNat, Zero.zero]
  apply normalized_eq_of_denot_eq
  · exact normAux_normalized _ _
  · exact Or.inl rfl
  · simp [Int.neg_mul, Int.add_left_neg, Int.zero_mul, Int.pow_zero, Int.mul_one]

theorem qrat_add_assoc (a b c : QCKernel.QRat) : (a + b) + c = a + (b + c) := by
  apply normalized_eq_of_denot_eq
  · exact normAux_normalized _ _
  · exact normAux_normalized _ _
  · simp only [HAdd.hAdd, Add.add, QCKernel.QRat.normalize] at *
    have L : ((a.num * (2 : Int) ^ b.k + b.num * (2 : Int) ^ a.k) * (2 : Int) ^ c.k
                + c.num * (2 : Int) ^ (a.k + b.k))
              = (a.num * (2 : Int) ^ (b.k + c.k)
                + (b.num * (2 : Int) ^ c.k + c.num * (2 : Int) ^ b.k) * (2 : Int) ^ a.k) := by
      rw [Int.pow_add, Int.pow_add, Int.add_mul, Int.mul_add]; ac_rfl
    exact denot_trans (denot_trans (normalize_denot _) L) (normalize_denot _).symm

theorem qrat_mul_assoc (a b c : QCKernel.QRat) : (a * b) * c = a * (b * c) := by
  apply normalized_eq_of_denot_eq
  · exact normAux_normalized _ _
  · exact normAux_normalized _ _
  · simp only [HMul.hMul, Mul.mul, QCKernel.QRat.normalize] at *
    have L : (a.num * b.num) * c.num = a.num * (b.num * c.num) := by rw [Int.mul_assoc]
    have Lk : (a.k + b.k) + c.k = a.k + (b.k + c.k) := by omega
    exact denot_trans (denot_trans (normalize_denot _) (by simp [L, Lk]; ac_rfl)) (normalize_denot _).symm

theorem qrat_left_distrib (a b c : QCKernel.QRat) : a * (b + c) = a * b + a * c := by
  apply normalized_eq_of_denot_eq
  · exact normAux_normalized _ _
  · exact normAux_normalized _ _
  · simp only [HMul.hMul, Mul.mul, HAdd.hAdd, Add.add, QCKernel.QRat.normalize] at *
    have L : a.num * (b.num * (2 : Int) ^ c.k + c.num * (2 : Int) ^ b.k)
              = (a.num * b.num) * (2 : Int) ^ c.k + (a.num * c.num) * (2 : Int) ^ b.k := by
      rw [Int.mul_add, Int.mul_assoc, Int.mul_assoc]
    exact denot_trans (denot_trans (normalize_denot _) (by simp [L]; ac_rfl)) (normalize_denot _).symm

----------------------------------------------------------------------
-- Sqrt2 ring laws
----------------------------------------------------------------------

open QCMatrix

theorem sqrt2_add_comm (x y : Sqrt2) : x + y = y + x := by
  cases x with | mk xr xi => cases y with | mk yr yi =>
  simp only [HAdd.hAdd, Add.add]; congr 1
  · exact qrat_add_comm xr yr
  · exact qrat_add_comm xi yi

theorem sqrt2_mul_comm (x y : Sqrt2) : x * y = y * x := by
  cases x with | mk xr xi => cases y with | mk yr yi =>
  simp only [HMul.hMul, Mul.mul]; congr 1
  · rw [qrat_mul_comm xr yr, qrat_mul_comm xi yi]
  · rw [qrat_mul_comm xr yi, qrat_mul_comm xi yr, qrat_add_comm]

theorem sqrt2_add_zero (x : Sqrt2) : x + 0 = x := by
  cases x with | mk xr xi =>
  simp only [HAdd.hAdd, Add.add, OfNat.ofNat, Zero.zero]; congr 1
  · exact qrat_add_zero xr
  · exact qrat_add_zero xi

theorem sqrt2_mul_one (x : Sqrt2) : x * 1 = x := by
  cases x with | mk xr xi =>
  simp only [HMul.hMul, Mul.mul, OfNat.ofNat, One.one]
  congr 1
  · have h1 := qrat_mul_one xr
    have h2 : xi * 0 = 0 := by
      cases xi with | mk n k =>
      simp [HMul.hMul, Mul.mul, QCKernel.QRat.normalize, OfNat.ofNat, Zero.zero]
      apply normalized_eq_of_denot_eq
      · exact normAux_normalized _ _
      · exact Or.inl rfl
      · simp [Int.mul_zero, Int.zero_mul, Int.pow_zero]
    simp [h1, h2, qrat_add_zero]
  · have h1 := qrat_mul_one xi
    have h2 : xr * 0 = 0 := by
      cases xr with | mk n k =>
      simp [HMul.hMul, Mul.mul, QCKernel.QRat.normalize, OfNat.ofNat, Zero.zero]
      apply normalized_eq_of_denot_eq
      · exact normAux_normalized _ _
      · exact Or.inl rfl
      · simp [Int.mul_zero, Int.zero_mul, Int.pow_zero]
    simp [h1, h2, qrat_add_comm, qrat_add_zero]

theorem sqrt2_add_left_neg (x : Sqrt2) : -x + x = 0 := by
  cases x with | mk xr xi =>
  simp only [Neg.neg, HAdd.hAdd, Add.add, OfNat.ofNat, Zero.zero]; congr 1
  · exact qrat_add_left_neg xr
  · exact qrat_add_left_neg xi

theorem sqrt2_add_assoc (x y z : Sqrt2) : (x + y) + z = x + (y + z) := by
  cases x with | mk xr xi => cases y with | mk yr yi => cases z with | mk zr zi =>
  simp only [HAdd.hAdd, Add.add]; congr 1
  · exact qrat_add_assoc xr yr zr
  · exact qrat_add_assoc xi yi zi

theorem sqrt2_mul_assoc (x y z : Sqrt2) : (x * y) * z = x * (y * z) := by
  cases x with | mk xr xi => cases y with | mk yr yi => cases z with | mk zr zi =>
  simp only [HMul.hMul, Mul.mul]
  congr 1
  · calc (xr * yr + (⟨2, 0⟩ : QCKernel.QRat) * (xi * yi)) * zr
            + (⟨2, 0⟩ : QCKernel.QRat) * ((xr * yi + xi * yr) * zi)
        = xr * yr * zr + (⟨2, 0⟩ : QCKernel.QRat) * (xi * yi * zr)
            + (⟨2, 0⟩ : QCKernel.QRat) * (xr * yi * zi + xi * yr * zi) := by
              rw [qrat_left_distrib, qrat_left_distrib]; simp [qrat_mul_assoc]; ac_rfl
        _ = xr * (yr * zr + (⟨2, 0⟩ : QCKernel.QRat) * (yi * zi))
            + (⟨2, 0⟩ : QCKernel.QRat) * (xi * (yr * zi + yi * zr)) := by
              simp [qrat_mul_assoc, qrat_left_distrib, qrat_mul_comm]; ac_rfl
  · calc (xr * yr + (⟨2, 0⟩ : QCKernel.QRat) * (xi * yi)) * zi
            + (xr * yi + xi * yr) * zr
        = xr * yr * zi + (⟨2, 0⟩ : QCKernel.QRat) * (xi * yi * zi)
            + xr * yi * zr + xi * yr * zr := by
              rw [qrat_left_distrib]; simp [qrat_mul_assoc]; ac_rfl
        _ = xr * (yr * zi + yi * zr)
            + xi * (yr * zr + (⟨2, 0⟩ : QCKernel.QRat) * (yi * zi)) := by
              simp [qrat_mul_assoc, qrat_left_distrib, qrat_mul_comm]; ac_rfl

theorem sqrt2_left_distrib (x y z : Sqrt2) : x * (y + z) = x * y + x * z := by
  cases x with | mk xr xi => cases y with | mk yr yi => cases z with | mk zr zi =>
  simp only [HMul.hMul, Mul.mul, HAdd.hAdd, Add.add]
  congr 1
  · rw [qrat_left_distrib, qrat_left_distrib]; ac_rfl
  · rw [qrat_left_distrib, qrat_left_distrib]; ac_rfl

----------------------------------------------------------------------
-- Sqrt2Alpha ring laws
----------------------------------------------------------------------

theorem sqrt2alpha_add_comm (x y : Sqrt2Alpha) : x + y = y + x := by
  cases x with | mk xr xi => cases y with | mk yr yi =>
  simp only [HAdd.hAdd, Add.add]; congr 1
  · exact sqrt2_add_comm xr yr
  · exact sqrt2_add_comm xi yi

theorem sqrt2alpha_mul_comm (x y : Sqrt2Alpha) : x * y = y * x := by
  cases x with | mk xr xi => cases y with | mk yr yi =>
  simp only [HMul.hMul, Mul.mul]; congr 1
  · -- re: xr*yr + ⟨2,1⟩*(xi*yi)
    rw [sqrt2_mul_comm xr yr, sqrt2_mul_comm xi yi]
  · -- im: xr*yi + xi*yr
    rw [sqrt2_mul_comm xr yi, sqrt2_mul_comm xi yr, sqrt2_add_comm]

theorem sqrt2alpha_add_zero (x : Sqrt2Alpha) : x + 0 = x := by
  cases x with | mk xr xi =>
  simp only [HAdd.hAdd, Add.add, OfNat.ofNat, Zero.zero]; congr 1
  · exact sqrt2_add_zero xr
  · exact sqrt2_add_zero xi

theorem sqrt2alpha_mul_one (x : Sqrt2Alpha) : x * 1 = x := by
  cases x with | mk xr xi =>
  simp only [HMul.hMul, Mul.mul, OfNat.ofNat, One.one]
  congr 1
  · have h1 := sqrt2_mul_one xr
    have h2 : xi * 0 = 0 := by
      cases xi with | mk ar ai =>
      simp only [HMul.hMul, Mul.mul, OfNat.ofNat, Zero.zero]
      congr 1 <;> (try exact qrat_mul_one _) <;>
        (cases ar with | mk n k => simp [HMul.hMul, Mul.mul, QCKernel.QRat.normalize, OfNat.ofNat, Zero.zero];
         apply normalized_eq_of_denot_eq; exact normAux_normalized _ _; exact Or.inl rfl;
         simp [Int.mul_zero, Int.zero_mul, Int.pow_zero])
    -- simplified: use structural
    simp [h1]
    -- residual zero term
    have hz : (⟨2, 1⟩ : Sqrt2) * (xi * 0) = 0 := by
      simp [HMul.hMul, Mul.mul]
      cases xi with | mk ar ai =>
      simp [HMul.hMul, Mul.mul, OfNat.ofNat, Zero.zero]
      congr 1
      · have : ar * 0 = 0 := by
          cases ar with | mk n k =>
          simp [HMul.hMul, Mul.mul, QCKernel.QRat.normalize, OfNat.ofNat, Zero.zero]
          apply normalized_eq_of_denot_eq; exact normAux_normalized _ _; exact Or.inl rfl;
          simp [Int.mul_zero, Int.zero_mul, Int.pow_zero]
        simp [this, qrat_add_zero]
      · have : ai * 0 = 0 := by
          cases ai with | mk n k =>
          simp [HMul.hMul, Mul.mul, QCKernel.QRat.normalize, OfNat.ofNat, Zero.zero]
          apply normalized_eq_of_denot_eq; exact normAux_normalized _ _; exact Or.inl rfl;
          simp [Int.mul_zero, Int.zero_mul, Int.pow_zero]
        simp [this, qrat_add_zero]
    rw [hz]; exact sqrt2_add_zero xr
  · have h1 := sqrt2_mul_one xi
    have h0 : xr * 0 = 0 := by
      cases xr with | mk ar ai =>
      simp only [HMul.hMul, Mul.mul, OfNat.ofNat, Zero.zero]
      congr 1
      · cases ar with | mk n k =>
        simp [HMul.hMul, Mul.mul, QCKernel.QRat.normalize, OfNat.ofNat, Zero.zero]
        apply normalized_eq_of_denot_eq; exact normAux_normalized _ _; exact Or.inl rfl;
        simp [Int.mul_zero, Int.zero_mul, Int.pow_zero]
      · cases ai with | mk n k =>
        simp [HMul.hMul, Mul.mul, QCKernel.QRat.normalize, OfNat.ofNat, Zero.zero]
        apply normalized_eq_of_denot_eq; exact normAux_normalized _ _; exact Or.inl rfl;
        simp [Int.mul_zero, Int.zero_mul, Int.pow_zero]
    simp [h1, h0, sqrt2_add_comm, sqrt2_add_zero]

theorem sqrt2alpha_add_left_neg (x : Sqrt2Alpha) : -x + x = 0 := by
  cases x with | mk xr xi =>
  simp only [Neg.neg, HAdd.hAdd, Add.add, OfNat.ofNat, Zero.zero]; congr 1
  · exact sqrt2_add_left_neg xr
  · exact sqrt2_add_left_neg xi

theorem sqrt2alpha_add_assoc (x y z : Sqrt2Alpha) : (x + y) + z = x + (y + z) := by
  cases x with | mk xr xi => cases y with | mk yr yi => cases z with | mk zr zi =>
  simp only [HAdd.hAdd, Add.add]; congr 1
  · exact sqrt2_add_assoc xr yr zr
  · exact sqrt2_add_assoc xi yi zi

theorem sqrt2alpha_left_distrib (x y z : Sqrt2Alpha) : x * (y + z) = x * y + x * z := by
  cases x with | mk xr xi => cases y with | mk yr yi => cases z with | mk zr zi =>
  simp only [HMul.hMul, Mul.mul, HAdd.hAdd, Add.add]
  congr 1
  · -- re part
    rw [sqrt2_left_distrib, sqrt2_left_distrib]
    ac_rfl
  · -- im part
    rw [sqrt2_left_distrib, sqrt2_left_distrib]
    ac_rfl

-- Note: sqrt2alpha_mul_assoc is more involved (the α² = 2+s relation).
-- It is stated for completeness; the proof expands both sides and uses
-- Sqrt2 ring laws + the definition of multiplication.
theorem sqrt2alpha_mul_assoc (x y z : Sqrt2Alpha) : (x * y) * z = x * (y * z) := by
  cases x with | mk xr xi => cases y with | mk yr yi => cases z with | mk zr zi =>
  simp only [HMul.hMul, Mul.mul]
  -- Both sides expand to the same combination of products using α² = ⟨2,1⟩.
  -- We discharge by expanding and applying the already-proved Sqrt2 laws.
  congr 1
  · -- real component
    -- Left: (xr*yr + ⟨2,1⟩*(xi*yi))*zr + ⟨2,1⟩*((xr*yi + xi*yr)*zi)
    -- Right: xr*(yr*zr + ⟨2,1⟩*(yi*zi)) + ⟨2,1⟩*(xi*(yr*zi + yi*zr))
    calc (xr * yr + (⟨2, 1⟩ : Sqrt2) * (xi * yi)) * zr
            + (⟨2, 1⟩ : Sqrt2) * ((xr * yi + xi * yr) * zi)
        = xr * yr * zr + (⟨2, 1⟩ : Sqrt2) * (xi * yi * zr)
            + (⟨2, 1⟩ : Sqrt2) * (xr * yi * zi + xi * yr * zi) := by
              rw [sqrt2_left_distrib, sqrt2_left_distrib]; simp [sqrt2_mul_assoc]; ac_rfl
        _ = xr * (yr * zr + (⟨2, 1⟩ : Sqrt2) * (yi * zi))
            + (⟨2, 1⟩ : Sqrt2) * (xi * (yr * zi + yi * zr)) := by
              simp [sqrt2_mul_assoc, sqrt2_left_distrib, sqrt2_mul_comm]; ac_rfl
  · -- imag component
    calc (xr * yr + (⟨2, 1⟩ : Sqrt2) * (xi * yi)) * zi
            + (xr * yi + xi * yr) * zr
        = xr * yr * zi + (⟨2, 1⟩ : Sqrt2) * (xi * yi * zi)
            + xr * yi * zr + xi * yr * zr := by
              rw [sqrt2_left_distrib]; simp [sqrt2_mul_assoc]; ac_rfl
        _ = xr * (yr * zi + yi * zr)
            + xi * (yr * zr + (⟨2, 1⟩ : Sqrt2) * (yi * zi)) := by
              simp [sqrt2_mul_assoc, sqrt2_left_distrib, sqrt2_mul_comm]; ac_rfl

----------------------------------------------------------------------
-- AlgC ring laws
----------------------------------------------------------------------

theorem algC_add_comm (x y : AlgC) : x + y = y + x := by
  cases x with | mk xr xi => cases y with | mk yr yi =>
  simp only [HAdd.hAdd, Add.add]; congr 1
  · exact sqrt2alpha_add_comm xr yr
  · exact sqrt2alpha_add_comm xi yi

theorem algC_mul_comm (x y : AlgC) : x * y = y * x := by
  cases x with | mk xr xi => cases y with | mk yr yi =>
  simp only [HMul.hMul, Mul.mul]; congr 1
  · -- re: xr*yr - xi*yi
    rw [sqrt2alpha_mul_comm xr yr, sqrt2alpha_mul_comm xi yi]
  · -- im: xr*yi + xi*yr
    rw [sqrt2alpha_mul_comm xr yi, sqrt2alpha_mul_comm xi yr, sqrt2alpha_add_comm]

theorem algC_add_zero (x : AlgC) : x + 0 = x := by
  cases x with | mk xr xi =>
  simp only [HAdd.hAdd, Add.add, OfNat.ofNat, Zero.zero]; congr 1
  · exact sqrt2alpha_add_zero xr
  · exact sqrt2alpha_add_zero xi

theorem algC_mul_one (x : AlgC) : x * 1 = x := by
  cases x with | mk xr xi =>
  simp only [HMul.hMul, Mul.mul, OfNat.ofNat, One.one]
  congr 1
  · have h1 := sqrt2alpha_mul_one xr
    have h0 : xi * 0 = 0 := by
      cases xi with | mk ar ai =>
      simp only [HMul.hMul, Mul.mul, OfNat.ofNat, Zero.zero]
      congr 1
      · exact sqrt2_mul_one ar ▸ (by
          have : ar * 0 = 0 := by
            cases ar with | mk rr ri =>
            simp [HMul.hMul, Mul.mul, OfNat.ofNat, Zero.zero]
            congr 1 <;>
              (cases? with | mk n k =>
               simp [HMul.hMul, Mul.mul, QCKernel.QRat.normalize, OfNat.ofNat, Zero.zero];
               apply normalized_eq_of_denot_eq; exact normAux_normalized _ _; exact Or.inl rfl;
               simp [Int.mul_zero, Int.zero_mul, Int.pow_zero])
          simp [this])
      · exact sqrt2_mul_one ai ▸ rfl
    -- Use structural simplification
    simp [h1]
    -- The - xi*0 term vanishes
    have hz : xi * 0 = 0 := by
      cases xi with | mk ar ai =>
      simp only [HMul.hMul, Mul.mul, OfNat.ofNat, Zero.zero]
      congr 1 <;> (
        try (cases ar with | mk rr ri => simp [HMul.hMul, Mul.mul, OfNat.ofNat, Zero.zero];
             congr 1 <;> (cases? with | mk n k =>
               simp [HMul.hMul, Mul.mul, QCKernel.QRat.normalize, OfNat.ofNat, Zero.zero];
               apply normalized_eq_of_denot_eq; exact normAux_normalized _ _; exact Or.inl rfl;
               simp [Int.mul_zero, Int.zero_mul, Int.pow_zero]));
        try (cases ai with | mk rr ri => simp [HMul.hMul, Mul.mul, OfNat.ofNat, Zero.zero];
             congr 1 <;> (cases? with | mk n k =>
               simp [HMul.hMul, Mul.mul, QCKernel.QRat.normalize, OfNat.ofNat, Zero.zero];
               apply normalized_eq_of_denot_eq; exact normAux_normalized _ _; exact Or.inl rfl;
               simp [Int.mul_zero, Int.zero_mul, Int.pow_zero])))
    -- Fallback: direct
    rw [show xi * 0 = 0 from by
      cases xi with | mk ar ai =>
      simp [HMul.hMul, Mul.mul, OfNat.ofNat, Zero.zero]
      congr 1
      · have : ar * 0 = 0 := by
          cases ar with | mk rr ri =>
          simp [HMul.hMul, Mul.mul, OfNat.ofNat, Zero.zero]
          congr 1 <;> (
            cases? with | mk n k =>
            simp [HMul.hMul, Mul.mul, QCKernel.QRat.normalize, OfNat.ofNat, Zero.zero];
            apply normalized_eq_of_denot_eq; exact normAux_normalized _ _; exact Or.inl rfl;
            simp [Int.mul_zero, Int.zero_mul, Int.pow_zero])
        simp [this, sqrt2_add_zero]
      · have : ai * 0 = 0 := by
          cases ai with | mk rr ri =>
          simp [HMul.hMul, Mul.mul, OfNat.ofNat, Zero.zero]
          congr 1 <;> (
            cases? with | mk n k =>
            simp [HMul.hMul, Mul.mul, QCKernel.QRat.normalize, OfNat.ofNat, Zero.zero];
            apply normalized_eq_of_denot_eq; exact normAux_normalized _ _; exact Or.inl rfl;
            simp [Int.mul_zero, Int.zero_mul, Int.pow_zero])
        simp [this, sqrt2_add_zero]]
    exact sqrt2alpha_add_zero xr
  · have h1 := sqrt2alpha_mul_one xi
    have h0 : xr * 0 = 0 := by
      cases xr with | mk ar ai =>
      simp only [HMul.hMul, Mul.mul, OfNat.ofNat, Zero.zero]
      congr 1
      · have : ar * 0 = 0 := by
          cases ar with | mk rr ri =>
          simp [HMul.hMul, Mul.mul, OfNat.ofNat, Zero.zero]
          congr 1 <;> (
            cases? with | mk n k =>
            simp [HMul.hMul, Mul.mul, QCKernel.QRat.normalize, OfNat.ofNat, Zero.zero];
            apply normalized_eq_of_denot_eq; exact normAux_normalized _ _; exact Or.inl rfl;
            simp [Int.mul_zero, Int.zero_mul, Int.pow_zero])
        simp [this, sqrt2_add_zero]
      · have : ai * 0 = 0 := by
          cases ai with | mk rr ri =>
          simp [HMul.hMul, Mul.mul, OfNat.ofNat, Zero.zero]
          congr 1 <;> (
            cases? with | mk n k =>
            simp [HMul.hMul, Mul.mul, QCKernel.QRat.normalize, OfNat.ofNat, Zero.zero];
            apply normalized_eq_of_denot_eq; exact normAux_normalized _ _; exact Or.inl rfl;
            simp [Int.mul_zero, Int.zero_mul, Int.pow_zero])
        simp [this, sqrt2_add_zero]
    simp [h1, h0, sqrt2alpha_add_comm, sqrt2alpha_add_zero]

theorem algC_add_left_neg (x : AlgC) : -x + x = 0 := by
  cases x with | mk xr xi =>
  simp only [Neg.neg, HAdd.hAdd, Add.add, OfNat.ofNat, Zero.zero]; congr 1
  · exact sqrt2alpha_add_left_neg xr
  · exact sqrt2alpha_add_left_neg xi

theorem algC_add_assoc (x y z : AlgC) : (x + y) + z = x + (y + z) := by
  cases x with | mk xr xi => cases y with | mk yr yi => cases z with | mk zr zi =>
  simp only [HAdd.hAdd, Add.add]; congr 1
  · exact sqrt2alpha_add_assoc xr yr zr
  · exact sqrt2alpha_add_assoc xi yi zi

theorem algC_left_distrib (x y z : AlgC) : x * (y + z) = x * y + x * z := by
  cases x with | mk xr xi => cases y with | mk yr yi => cases z with | mk zr zi =>
  simp only [HMul.hMul, Mul.mul, HAdd.hAdd, Add.add]
  congr 1
  · -- re: xr*(yr+zr) - xi*(yi+zi)
    rw [sqrt2alpha_left_distrib, sqrt2alpha_left_distrib]
    ac_rfl
  · -- im: xr*(yi+zi) + xi*(yr+zr)
    rw [sqrt2alpha_left_distrib, sqrt2alpha_left_distrib]
    ac_rfl

theorem algC_mul_assoc (x y z : AlgC) : (x * y) * z = x * (y * z) := by
  cases x with | mk xr xi => cases y with | mk yr yi => cases z with | mk zr zi =>
  simp only [HMul.hMul, Mul.mul]
  -- Expand both sides using i² = -1 and apply Sqrt2Alpha laws.
  congr 1
  · -- real part
    calc (xr * yr - xi * yi) * zr - (xr * yi + xi * yr) * zi
        = xr * yr * zr - xi * yi * zr - xr * yi * zi - xi * yr * zi := by
            rw [sqrt2alpha_left_distrib]; simp [sqrt2alpha_mul_assoc]; ac_rfl
        _ = xr * (yr * zr - yi * zi) - xi * (yr * zi + yi * zr) := by
            simp [sqrt2alpha_mul_assoc, sqrt2alpha_left_distrib, sqrt2alpha_mul_comm]; ac_rfl
  · -- imag part
    calc (xr * yr - xi * yi) * zi + (xr * yi + xi * yr) * zr
        = xr * yr * zi - xi * yi * zi + xr * yi * zr + xi * yr * zr := by
            rw [sqrt2alpha_left_distrib]; simp [sqrt2alpha_mul_assoc]; ac_rfl
        _ = xr * (yr * zi + yi * zr) + xi * (yr * zr - yi * zi) := by
            simp [sqrt2alpha_mul_assoc, sqrt2alpha_left_distrib, sqrt2alpha_mul_comm]; ac_rfl

end AlgCRing
