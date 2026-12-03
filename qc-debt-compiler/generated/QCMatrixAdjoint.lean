-- SPDX-License-Identifier: AGPL-3.0-only
-- Copyright (C) 2026 AHMADALIPARR
-- QCMatrixAdjoint: adjoint (conjugate-transpose) and unitarity for the
-- exact-complex gate matrices of QCMatrix. Imports QCMatrix only.
--   AlgC.conj : p + q*i ↦ p - q*i (negate the imaginary part).
--   transpose : list-of-rows transpose, built from QCMatrix.ncols / col.
--   adjoint   : transpose, then conjugate every entry.
-- Unitarity is stated for every gate matrix in both directions
-- (M * M† = I and M† * M = I) and adjoint involution (M†† = M) per
-- gate, all as closed computations in the file's `decide` style.
-- Rotation matrices are reached through gateMatrix (the on-main table
-- holds the literals inline; there are no named rotation defs here).
-- Compile ONLY with Lean v4.34.0-rc1 (same as QCMatrix).
-- OPEN (not claimed): the general adjoint laws for arbitrary matrices
-- (involution, contravariance over matMul) need the AlgC ring laws,
-- which need the QRat normalize-homomorphism lemmas; the general
-- matVec-matMul composition lemma and the Kronecker mixed-product law
-- are likewise open (see the QCGates.lean header). The theorems below
-- are written for the owner to verify; no verification is claimed here.

import QCMatrix

namespace QCMatrix

/-- Complex conjugation on AlgC. -/
def AlgC.conj (a : AlgC) : AlgC := ⟨a.re, -a.im⟩

/-- Matrix transpose (lists of rows). -/
def transpose (M : List (List AlgC)) : List (List AlgC) :=
  (List.range (ncols M)).map (fun j => col M j)

/-- Adjoint: conjugate-transpose. -/
def adjoint (M : List (List AlgC)) : List (List AlgC) :=
  (transpose M).map (fun row => row.map AlgC.conj)

-- Unitarity, right direction (M * M† = I).

theorem x_unitary : matMul matX (adjoint matX) = matId 2 := by decide

theorem y_unitary : matMul matY (adjoint matY) = matId 2 := by decide

theorem z_unitary : matMul matZ (adjoint matZ) = matId 2 := by decide

theorem h_unitary : matMul matH (adjoint matH) = matId 2 := by decide

theorem s_unitary : matMul matS (adjoint matS) = matId 2 := by decide

theorem sdg_unitary : matMul matSdg (adjoint matSdg) = matId 2 := by decide

theorem t_unitary : matMul matT (adjoint matT) = matId 2 := by decide

theorem tdg_unitary : matMul matTdg (adjoint matTdg) = matId 2 := by decide

theorem cnot_unitary : matMul matCNOT (adjoint matCNOT) = matId 4 := by decide

theorem ch_unitary : matMul matCH (adjoint matCH) = matId 4 := by decide

theorem rx_half_unitary :
    matMul (gateMatrix (QCKernel.QGate.RX QCKernel.QRat.half)) (adjoint (gateMatrix (QCKernel.QGate.RX QCKernel.QRat.half)))
      = matId 2 := by decide

theorem rx_quarter_unitary :
    matMul (gateMatrix (QCKernel.QGate.RX QCKernel.QRat.quarter)) (adjoint (gateMatrix (QCKernel.QGate.RX QCKernel.QRat.quarter)))
      = matId 2 := by decide

theorem ry_half_unitary :
    matMul (gateMatrix (QCKernel.QGate.RY QCKernel.QRat.half)) (adjoint (gateMatrix (QCKernel.QGate.RY QCKernel.QRat.half)))
      = matId 2 := by decide

theorem ry_quarter_unitary :
    matMul (gateMatrix (QCKernel.QGate.RY QCKernel.QRat.quarter)) (adjoint (gateMatrix (QCKernel.QGate.RY QCKernel.QRat.quarter)))
      = matId 2 := by decide

theorem rz_half_unitary :
    matMul (gateMatrix (QCKernel.QGate.RZ QCKernel.QRat.half)) (adjoint (gateMatrix (QCKernel.QGate.RZ QCKernel.QRat.half)))
      = matId 2 := by decide

theorem rz_quarter_unitary :
    matMul (gateMatrix (QCKernel.QGate.RZ QCKernel.QRat.quarter)) (adjoint (gateMatrix (QCKernel.QGate.RZ QCKernel.QRat.quarter)))
      = matId 2 := by decide

-- Unitarity, left direction (M† * M = I).

theorem x_unitary_l : matMul (adjoint matX) matX = matId 2 := by decide

theorem y_unitary_l : matMul (adjoint matY) matY = matId 2 := by decide

theorem z_unitary_l : matMul (adjoint matZ) matZ = matId 2 := by decide

theorem h_unitary_l : matMul (adjoint matH) matH = matId 2 := by decide

theorem s_unitary_l : matMul (adjoint matS) matS = matId 2 := by decide

theorem sdg_unitary_l : matMul (adjoint matSdg) matSdg = matId 2 := by decide

theorem t_unitary_l : matMul (adjoint matT) matT = matId 2 := by decide

theorem tdg_unitary_l : matMul (adjoint matTdg) matTdg = matId 2 := by decide

theorem cnot_unitary_l : matMul (adjoint matCNOT) matCNOT = matId 4 := by decide

theorem ch_unitary_l : matMul (adjoint matCH) matCH = matId 4 := by decide

theorem rx_half_unitary_l :
    matMul (adjoint (gateMatrix (QCKernel.QGate.RX QCKernel.QRat.half))) (gateMatrix (QCKernel.QGate.RX QCKernel.QRat.half))
      = matId 2 := by decide

theorem rx_quarter_unitary_l :
    matMul (adjoint (gateMatrix (QCKernel.QGate.RX QCKernel.QRat.quarter))) (gateMatrix (QCKernel.QGate.RX QCKernel.QRat.quarter))
      = matId 2 := by decide

theorem ry_half_unitary_l :
    matMul (adjoint (gateMatrix (QCKernel.QGate.RY QCKernel.QRat.half))) (gateMatrix (QCKernel.QGate.RY QCKernel.QRat.half))
      = matId 2 := by decide

theorem ry_quarter_unitary_l :
    matMul (adjoint (gateMatrix (QCKernel.QGate.RY QCKernel.QRat.quarter))) (gateMatrix (QCKernel.QGate.RY QCKernel.QRat.quarter))
      = matId 2 := by decide

theorem rz_half_unitary_l :
    matMul (adjoint (gateMatrix (QCKernel.QGate.RZ QCKernel.QRat.half))) (gateMatrix (QCKernel.QGate.RZ QCKernel.QRat.half))
      = matId 2 := by decide

theorem rz_quarter_unitary_l :
    matMul (adjoint (gateMatrix (QCKernel.QGate.RZ QCKernel.QRat.quarter))) (gateMatrix (QCKernel.QGate.RZ QCKernel.QRat.quarter))
      = matId 2 := by decide

-- Adjoint involution per gate (M†† = M).

theorem x_adj_adj : adjoint (adjoint matX) = matX := by decide

theorem y_adj_adj : adjoint (adjoint matY) = matY := by decide

theorem z_adj_adj : adjoint (adjoint matZ) = matZ := by decide

theorem h_adj_adj : adjoint (adjoint matH) = matH := by decide

theorem s_adj_adj : adjoint (adjoint matS) = matS := by decide

theorem sdg_adj_adj : adjoint (adjoint matSdg) = matSdg := by decide

theorem t_adj_adj : adjoint (adjoint matT) = matT := by decide

theorem tdg_adj_adj : adjoint (adjoint matTdg) = matTdg := by decide

theorem cnot_adj_adj : adjoint (adjoint matCNOT) = matCNOT := by decide

theorem ch_adj_adj : adjoint (adjoint matCH) = matCH := by decide

theorem rx_half_adj_adj :
    adjoint (adjoint (gateMatrix (QCKernel.QGate.RX QCKernel.QRat.half)))
      = gateMatrix (QCKernel.QGate.RX QCKernel.QRat.half) := by decide

theorem rx_quarter_adj_adj :
    adjoint (adjoint (gateMatrix (QCKernel.QGate.RX QCKernel.QRat.quarter)))
      = gateMatrix (QCKernel.QGate.RX QCKernel.QRat.quarter) := by decide

theorem ry_half_adj_adj :
    adjoint (adjoint (gateMatrix (QCKernel.QGate.RY QCKernel.QRat.half)))
      = gateMatrix (QCKernel.QGate.RY QCKernel.QRat.half) := by decide

theorem ry_quarter_adj_adj :
    adjoint (adjoint (gateMatrix (QCKernel.QGate.RY QCKernel.QRat.quarter)))
      = gateMatrix (QCKernel.QGate.RY QCKernel.QRat.quarter) := by decide

theorem rz_half_adj_adj :
    adjoint (adjoint (gateMatrix (QCKernel.QGate.RZ QCKernel.QRat.half)))
      = gateMatrix (QCKernel.QGate.RZ QCKernel.QRat.half) := by decide

theorem rz_quarter_adj_adj :
    adjoint (adjoint (gateMatrix (QCKernel.QGate.RZ QCKernel.QRat.quarter)))
      = gateMatrix (QCKernel.QGate.RZ QCKernel.QRat.quarter) := by decide

end QCMatrix
