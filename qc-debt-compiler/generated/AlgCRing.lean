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
-- NEXT (not claimed): the denotation lemmas — normAux preserves the
-- value (normAux_denot), two normalized QRats with equal denotation
-- are equal (normalized_eq_of_denot_eq), and from those the
-- normalize homomorphism (normalize_add, normalize_mul) and the full
-- AlgC ring laws (associativity, commutativity, distributivity for
-- arbitrary AlgC). Those are the next hand-written lemmas, built on
-- the ones proved here. No sorry, no Admitted, no decide. The
-- theorems below are written for the owner to verify; no verification
-- is claimed here.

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
        have hne : ¬ (n % 2 = 0) := by omega
        simp [QCKernel.QRat.normalize, QCKernel.QRat.normAux, hne]

/-- normalize is idempotent. -/
theorem normalize_normalize (q : QCKernel.QRat) :
    QCKernel.QRat.normalize (QCKernel.QRat.normalize q) = QCKernel.QRat.normalize q := by
  apply normalize_of_normalized
  exact normAux_normalized q.k q.num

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
