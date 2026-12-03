-- SPDX-License-Identifier: AGPL-3.0-only
-- Copyright (C) 2026 AHMADALIPARR
-- AlgCRing: QRat normalization and the exact-complex constants.
-- The normalization defect (owner's witness): QRat's constructor is
-- unrestricted, so `⟨2, 1⟩` and `⟨1, 0⟩` are both legal QRats, both
-- denote 1, and structural DecidableEq says they are NOT equal.
-- Only `normalize` identifies them. `Add` and `Mul` wrap their results
-- in `normalize`, so operations stay canonical, but a raw constructor
-- call bypasses that entirely, and `Neg` does not normalize.
-- This file proves the normalization facts ONCE, as closed computations
-- in the file's `decide` style, for the values the pipeline actually
-- uses (0, 1, half, quarter and their sums/products/negations) and for
-- the AlgC constants built from them (halfS, ePi4). Compile ONLY with
-- Lean v4.34.0-rc1 (same as QCMatrix).
-- OPEN (not claimed): the general lemmas for arbitrary QRats --
-- normalize idempotent (normalize (normalize q) = normalize q),
-- normalize_add (normalize (a + b) = normalize (normalize a +
-- normalize b)), normalize_mul, and the full AlgC ring laws
-- (associativity, commutativity, distributivity for arbitrary AlgC).
-- Those need induction on normAux's recursion (k) with Int parity
-- reasoning; they are stated here only as open work, never as theorems
-- with unproved proofs. No sorry, no Admitted. The theorems below are
-- written for the owner to verify; no verification is claimed here.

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

end AlgCRing
