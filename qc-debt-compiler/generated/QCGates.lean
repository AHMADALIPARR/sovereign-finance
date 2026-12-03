-- SPDX-License-Identifier: AGPL-3.0-only
-- Copyright (C) 2026 AHMADALIPARR
-- QCGates: gate-action lemma library for the QC-DEBT proof-obligation compiler.
--
-- Imports QCMatrix only (no duplicate kernel). Method: an operator is proved by
-- its action on every computational basis state (a closed computation, discharged
-- by `decide`), never by a large matrix product. Single-gate basis actions are
-- the base cases; controlled gates, SWAP and CCNOT are built from them; the
-- CCNOT phase-polynomial decomposition is proved as a sparse action on all 8
-- basis states, and its column matrix is proved equal to matCCNOT.
--
-- What is NOT proved here (recorded open, never claimed):
-- * the general matrix-level composition lemma
--   `matVec (matMul A B) v = matVec A (matVec B v)` for variable A, B, v, and
--   the Kronecker mixed-product law. Both need the AlgC ring laws
--   (add/mul associativity, commutativity, distributivity), which need the
--   QRat normalize-homomorphism lemmas. Those are the next obligation.
-- * the 8x8 matrix-product form of the CCNOT decomposition (a 15-fold 8x8
--   matMul is infeasible for `decide`); the operator correspondence on all
--   basis states is proved instead, which determines the operator.
-- * entanglement, error correction, fault tolerance: no semantics for them
--   exists in the kernel, and none is invented here. Arbitrary circuits are
--   not assumed entangled, error-correcting or fault-tolerant.
--
-- Compile ONLY with Lean v4.34.0-rc1.

import QCMatrix

-- The 8-element list patterns in the sparse 3-qubit actions need deeper
-- elaborator recursion than the default (512); 10000 is NOT enough (measured:
-- the match still fails at 10000, works at 100000). The computations are all
-- finite closed terms, so this only admits legitimate recursion.
set_option maxRecDepth 100000

namespace QCGates

open QCMatrix QCKernel

/-- Matrix-vector product over AlgC (each row dotted with v). -/
def matVec (M : List (List AlgC)) (v : List AlgC) : List AlgC :=
  M.map (fun row => dot row v)

/-- 1-qubit computational basis. -/
def ket0 : List AlgC := [1, 0]
def ket1 : List AlgC := [0, 1]

/-- 2-qubit computational basis, |q0 q1⟩, q0 most significant. -/
def ket00 : List AlgC := [1, 0, 0, 0]
def ket01 : List AlgC := [0, 1, 0, 0]
def ket10 : List AlgC := [0, 0, 1, 0]
def ket11 : List AlgC := [0, 0, 0, 1]

/-- 3-qubit computational basis, |q0 q1 q2⟩, q0 most significant. -/
def ket000 : List AlgC := [1, 0, 0, 0, 0, 0, 0, 0]
def ket001 : List AlgC := [0, 1, 0, 0, 0, 0, 0, 0]
def ket010 : List AlgC := [0, 0, 1, 0, 0, 0, 0, 0]
def ket011 : List AlgC := [0, 0, 0, 1, 0, 0, 0, 0]
def ket100 : List AlgC := [0, 0, 0, 0, 1, 0, 0, 0]
def ket101 : List AlgC := [0, 0, 0, 0, 0, 1, 0, 0]
def ket110 : List AlgC := [0, 0, 0, 0, 0, 0, 1, 0]
def ket111 : List AlgC := [0, 0, 0, 0, 0, 0, 0, 1]

-- Single-gate basis actions (base cases, all by decide). --

theorem x_ket0 : matVec matX ket0 = ket1 := by decide
theorem x_ket1 : matVec matX ket1 = ket0 := by decide

theorem y_ket0 : matVec matY ket0 = [0, AlgC.ii] := by decide
theorem y_ket1 : matVec matY ket1 = [-AlgC.ii, 0] := by decide

theorem z_ket0 : matVec matZ ket0 = ket0 := by decide
theorem z_ket1 : matVec matZ ket1 = [0, -1] := by decide

theorem h_ket0 : matVec matH ket0 = [halfS, halfS] := by decide
theorem h_ket1 : matVec matH ket1 = [halfS, -halfS] := by decide

theorem s_ket0 : matVec matS ket0 = ket0 := by decide
theorem s_ket1 : matVec matS ket1 = [0, AlgC.ii] := by decide
theorem sdg_ket0 : matVec matSdg ket0 = ket0 := by decide
theorem sdg_ket1 : matVec matSdg ket1 = [0, -AlgC.ii] := by decide

theorem t_ket0 : matVec matT ket0 = ket0 := by decide
theorem t_ket1 : matVec matT ket1 = [0, ePi4] := by decide
theorem tdg_ket0 : matVec matTdg ket0 = ket0 := by decide
theorem tdg_ket1 : matVec matTdg ket1 = [0, eNegPi4] := by decide

-- Rotations at the two corpus angles (pi/2 = half, pi/4 = quarter). --

theorem rx_half_ket0 :
    matVec (gateMatrix (QGate.RX QRat.half)) ket0 = [halfS, -AlgC.ii * halfS] := by decide
theorem rx_half_ket1 :
    matVec (gateMatrix (QGate.RX QRat.half)) ket1 = [-AlgC.ii * halfS, halfS] := by decide
theorem ry_half_ket0 :
    matVec (gateMatrix (QGate.RY QRat.half)) ket0 = [halfS, halfS] := by decide
theorem ry_half_ket1 :
    matVec (gateMatrix (QGate.RY QRat.half)) ket1 = [-halfS, halfS] := by decide
theorem rz_half_ket0 :
    matVec (gateMatrix (QGate.RZ QRat.half)) ket0 = [eNegPi4, 0] := by decide
theorem rz_half_ket1 :
    matVec (gateMatrix (QGate.RZ QRat.half)) ket1 = [0, ePi4] := by decide

theorem rx_quarter_ket0 :
    matVec (gateMatrix (QGate.RX QRat.quarter)) ket0 = [cosPi8, -AlgC.ii * sinPi8] := by decide
theorem rx_quarter_ket1 :
    matVec (gateMatrix (QGate.RX QRat.quarter)) ket1 = [-AlgC.ii * sinPi8, cosPi8] := by decide
theorem ry_quarter_ket0 :
    matVec (gateMatrix (QGate.RY QRat.quarter)) ket0 = [cosPi8, sinPi8] := by decide
theorem ry_quarter_ket1 :
    matVec (gateMatrix (QGate.RY QRat.quarter)) ket1 = [-sinPi8, cosPi8] := by decide
theorem rz_quarter_ket0 :
    matVec (gateMatrix (QGate.RZ QRat.quarter)) ket0 = [eNegPi8, 0] := by decide
theorem rz_quarter_ket1 :
    matVec (gateMatrix (QGate.RZ QRat.quarter)) ket1 = [0, ePi8] := by decide

-- CNOT / CH basis actions. --

theorem cnot_ket00 : matVec matCNOT ket00 = ket00 := by decide
theorem cnot_ket01 : matVec matCNOT ket01 = ket01 := by decide
theorem cnot_ket10 : matVec matCNOT ket10 = ket11 := by decide
theorem cnot_ket11 : matVec matCNOT ket11 = ket10 := by decide

theorem ch_ket00 : matVec matCH ket00 = ket00 := by decide
theorem ch_ket01 : matVec matCH ket01 = ket01 := by decide
theorem ch_ket10 : matVec matCH ket10 = [0, 0, halfS, halfS] := by decide
theorem ch_ket11 : matVec matCH ket11 = [0, 0, halfS, -halfS] := by decide

-- Named squares and inverses: reuse of the QCMatrix decide theorems,
-- not re-proofs. --

theorem x_sq_gate : matMul matX matX = matId 2 := x_sq
theorem y_sq_gate : matMul matY matY = matId 2 := by decide
theorem z_sq_gate : matMul matZ matZ = matId 2 := by decide
theorem h_sq_gate : matMul matH matH = matId 2 := h_sq
theorem s_sq_gate : matMul matS matS = matZ := s_sq
theorem t_sq_gate : matMul matT matT = matS := t_sq
theorem sdg_s_gate : matMul matSdg matS = matId 2 := sdg_s
theorem s_sdg_gate : matMul matS matSdg = matId 2 := by decide
theorem tdg_t_gate : matMul matTdg matT = matId 2 := tdg_t
theorem t_tdg_gate : matMul matT matTdg = matId 2 := by decide
theorem cnot_sq_gate : matMul matCNOT matCNOT = matId 4 := cnot_sq
theorem ch_sq_gate : matMul matCH matCH = matId 4 := ch_sq

-- Rotation squares, by reference to the QCMatrix decide theorems. --

theorem rx_half_sq_gate :
    matMul (gateMatrix (QGate.RX QRat.half)) (gateMatrix (QGate.RX QRat.half))
      = [[0, -AlgC.ii], [-AlgC.ii, 0]] := rx_half_sq
theorem rz_quarter_sq_gate :
    matMul (gateMatrix (QGate.RZ QRat.quarter)) (gateMatrix (QGate.RZ QRat.quarter))
      = [[eNegPi4, 0], [0, ePi4]] := rz_quarter_sq
theorem rz_quarter_sq_is_rz_half :
    matMul (gateMatrix (QGate.RZ QRat.quarter)) (gateMatrix (QGate.RZ QRat.quarter))
      = gateMatrix (QGate.RZ QRat.half) := by decide
theorem ry_half_sq_gate :
    matMul (gateMatrix (QGate.RY QRat.half)) (gateMatrix (QGate.RY QRat.half))
      = [[0, -1], [1, 0]] := by decide

-- Controlled gates. --

def ctrlMat (m00 m01 m10 m11 : AlgC) : List (List AlgC) :=
  [[1, 0, 0, 0], [0, 1, 0, 0], [0, 0, m00, m01], [0, 0, m10, m11]]

def matCZ : List (List AlgC) :=
  [[1, 0, 0, 0], [0, 1, 0, 0], [0, 0, 1, 0], [0, 0, 0, -1]]

theorem ctrl_x_eq_cnot : ctrlMat 0 1 1 0 = matCNOT := by decide
theorem ctrl_z_eq_cz : ctrlMat 1 0 0 (-1) = matCZ := by decide
theorem ctrl_h_eq_ch : ctrlMat halfS halfS halfS (-halfS) = matCH := by decide

theorem cz_ket00 : matVec matCZ ket00 = ket00 := by decide
theorem cz_ket01 : matVec matCZ ket01 = ket01 := by decide
theorem cz_ket10 : matVec matCZ ket10 = ket10 := by decide
theorem cz_ket11 : matVec matCZ ket11 = [0, 0, 0, -1] := by decide

-- SWAP: three CNOTs, control/target swapped in the middle one. --

def matSWAP : List (List AlgC) :=
  [[1, 0, 0, 0], [0, 0, 1, 0], [0, 1, 0, 0], [0, 0, 0, 1]]

def matCNOT21 : List (List AlgC) :=
  [[1, 0, 0, 0], [0, 0, 0, 1], [0, 0, 1, 0], [0, 1, 0, 0]]

theorem swap_ket00 : matVec matSWAP ket00 = ket00 := by decide
theorem swap_ket01 : matVec matSWAP ket01 = ket10 := by decide
theorem swap_ket10 : matVec matSWAP ket10 = ket01 := by decide
theorem swap_ket11 : matVec matSWAP ket11 = ket11 := by decide
theorem swap_sq : matMul matSWAP matSWAP = matId 4 := by decide
theorem swap_eq_3cnot :
    matMul matCNOT (matMul matCNOT21 matCNOT) = matSWAP := by decide

-- CCNOT (Toffoli): 8x8, identity with |110⟩ ↔ |111⟩. --

def matCCNOT : List (List AlgC) :=
  [[1, 0, 0, 0, 0, 0, 0, 0],
   [0, 1, 0, 0, 0, 0, 0, 0],
   [0, 0, 1, 0, 0, 0, 0, 0],
   [0, 0, 0, 1, 0, 0, 0, 0],
   [0, 0, 0, 0, 1, 0, 0, 0],
   [0, 0, 0, 0, 0, 1, 0, 0],
   [0, 0, 0, 0, 0, 0, 0, 1],
   [0, 0, 0, 0, 0, 0, 1, 0]]

def ctrlCtrlMat (m00 m01 m10 m11 : AlgC) : List (List AlgC) :=
  [[1, 0, 0, 0, 0, 0, 0, 0],
   [0, 1, 0, 0, 0, 0, 0, 0],
   [0, 0, 1, 0, 0, 0, 0, 0],
   [0, 0, 0, 1, 0, 0, 0, 0],
   [0, 0, 0, 0, 1, 0, 0, 0],
   [0, 0, 0, 0, 0, 1, 0, 0],
   [0, 0, 0, 0, 0, 0, m00, m01],
   [0, 0, 0, 0, 0, 0, m10, m11]]

theorem ctrl_ctrl_x_eq_ccnot : ctrlCtrlMat 0 1 1 0 = matCCNOT := by decide

theorem ccnot_ket000 : matVec matCCNOT ket000 = ket000 := by decide
theorem ccnot_ket001 : matVec matCCNOT ket001 = ket001 := by decide
theorem ccnot_ket010 : matVec matCCNOT ket010 = ket010 := by decide
theorem ccnot_ket011 : matVec matCCNOT ket011 = ket011 := by decide
theorem ccnot_ket100 : matVec matCCNOT ket100 = ket100 := by decide
theorem ccnot_ket101 : matVec matCCNOT ket101 = ket101 := by decide
theorem ccnot_ket110 : matVec matCCNOT ket110 = ket111 := by decide
theorem ccnot_ket111 : matVec matCCNOT ket111 = ket110 := by decide

-- CCNOT is its own inverse on every basis state (by rewriting, not decide). --

theorem ccnot_inv_ket000 :
    matVec matCCNOT (matVec matCCNOT ket000) = ket000 := by rw [ccnot_ket000, ccnot_ket000]
theorem ccnot_inv_ket001 :
    matVec matCCNOT (matVec matCCNOT ket001) = ket001 := by rw [ccnot_ket001, ccnot_ket001]
theorem ccnot_inv_ket010 :
    matVec matCCNOT (matVec matCCNOT ket010) = ket010 := by rw [ccnot_ket010, ccnot_ket010]
theorem ccnot_inv_ket011 :
    matVec matCCNOT (matVec matCCNOT ket011) = ket011 := by rw [ccnot_ket011, ccnot_ket011]
theorem ccnot_inv_ket100 :
    matVec matCCNOT (matVec matCCNOT ket100) = ket100 := by rw [ccnot_ket100, ccnot_ket100]
theorem ccnot_inv_ket101 :
    matVec matCCNOT (matVec matCCNOT ket101) = ket101 := by rw [ccnot_ket101, ccnot_ket101]
theorem ccnot_inv_ket110 :
    matVec matCCNOT (matVec matCCNOT ket110) = ket110 := by rw [ccnot_ket110, ccnot_ket111]
theorem ccnot_inv_ket111 :
    matVec matCCNOT (matVec matCCNOT ket111) = ket111 := by rw [ccnot_ket111, ccnot_ket110]

-- Reversible NAND: CCNOT with the target initialized to |1⟩ computes
-- NOT (a AND b) on the target, leaving the controls untouched.
-- (By reference to the CCNOT basis actions, not re-proved.) --

theorem nand_00 : matVec matCCNOT ket001 = ket001 := ccnot_ket001
theorem nand_01 : matVec matCCNOT ket011 = ket011 := ccnot_ket011
theorem nand_10 : matVec matCCNOT ket101 = ket101 := ccnot_ket101
theorem nand_11 : matVec matCCNOT ket111 = ket110 := ccnot_ket111

-- Sparse 3-qubit gate actions (pattern match on the 8-entry state vector).
-- q0 is the most significant bit: index = 4*q0 + 2*q1 + q2. --

def actH0 (v : List AlgC) : List AlgC :=
  match v with
  | [a, b, c, d, e, f, g, h] =>
    [halfS * (a + e), halfS * (b + f), halfS * (c + g), halfS * (d + h),
     halfS * (a - e), halfS * (b - f), halfS * (c - g), halfS * (d - h)]
  | _ => v

def actH1 (v : List AlgC) : List AlgC :=
  match v with
  | [a, b, c, d, e, f, g, h] =>
    [halfS * (a + c), halfS * (b + d), halfS * (a - c), halfS * (b - d),
     halfS * (e + g), halfS * (f + h), halfS * (e - g), halfS * (f - h)]
  | _ => v

def actH2 (v : List AlgC) : List AlgC :=
  match v with
  | [a, b, c, d, e, f, g, h] =>
    [halfS * (a + b), halfS * (a - b), halfS * (c + d), halfS * (c - d),
     halfS * (e + f), halfS * (e - f), halfS * (g + h), halfS * (g - h)]
  | _ => v

def actT0 (v : List AlgC) : List AlgC :=
  match v with
  | [a, b, c, d, e, f, g, h] =>
    [a, b, c, d, ePi4 * e, ePi4 * f, ePi4 * g, ePi4 * h]
  | _ => v

def actT1 (v : List AlgC) : List AlgC :=
  match v with
  | [a, b, c, d, e, f, g, h] =>
    [a, b, ePi4 * c, ePi4 * d, e, f, ePi4 * g, ePi4 * h]
  | _ => v

def actT2 (v : List AlgC) : List AlgC :=
  match v with
  | [a, b, c, d, e, f, g, h] =>
    [a, ePi4 * b, c, ePi4 * d, e, ePi4 * f, g, ePi4 * h]
  | _ => v

def actTdg0 (v : List AlgC) : List AlgC :=
  match v with
  | [a, b, c, d, e, f, g, h] =>
    [a, b, c, d, eNegPi4 * e, eNegPi4 * f, eNegPi4 * g, eNegPi4 * h]
  | _ => v

def actTdg1 (v : List AlgC) : List AlgC :=
  match v with
  | [a, b, c, d, e, f, g, h] =>
    [a, b, eNegPi4 * c, eNegPi4 * d, e, f, eNegPi4 * g, eNegPi4 * h]
  | _ => v

def actTdg2 (v : List AlgC) : List AlgC :=
  match v with
  | [a, b, c, d, e, f, g, h] =>
    [a, eNegPi4 * b, c, eNegPi4 * d, e, eNegPi4 * f, g, eNegPi4 * h]
  | _ => v

def actCNOT01 (v : List AlgC) : List AlgC :=
  match v with
  | [a, b, c, d, e, f, g, h] => [a, b, c, d, g, h, e, f]
  | _ => v

def actCNOT02 (v : List AlgC) : List AlgC :=
  match v with
  | [a, b, c, d, e, f, g, h] => [a, b, c, d, f, e, h, g]
  | _ => v

def actCNOT12 (v : List AlgC) : List AlgC :=
  match v with
  | [a, b, c, d, e, f, g, h] => [a, b, d, c, e, f, h, g]
  | _ => v

-- CCNOT phase-polynomial decomposition (Barenco et al. / Nielsen & Chuang
-- Fig. 4.25), circuit order, first-applied first:
-- H₂, CNOT₁₂, T†₂, CNOT₀₂, T₂, CNOT₁₂, T†₂, CNOT₀₂, T₁, T₂, H₂, CNOT₀₁,
-- T₀, T†₁, CNOT₀₁.  15 gates: 2 H, 6 CNOT, 7 T/T†, using only the CNOT, H,
-- T and Tdg semantics already in QCMatrix. --

def decompAct (v : List AlgC) : List AlgC :=
  actCNOT01 (actTdg1 (actT0 (actCNOT01 (actH2 (actT2 (actT1
    (actCNOT02 (actTdg2 (actCNOT12 (actT2 (actCNOT02 (actTdg2
      (actCNOT12 (actH2 v))))))))))))))

theorem decomp_ket000 : decompAct ket000 = ket000 := by decide
theorem decomp_ket001 : decompAct ket001 = ket001 := by decide
theorem decomp_ket010 : decompAct ket010 = ket010 := by decide
theorem decomp_ket011 : decompAct ket011 = ket011 := by decide
theorem decomp_ket100 : decompAct ket100 = ket100 := by decide
theorem decomp_ket101 : decompAct ket101 = ket101 := by decide
theorem decomp_ket110 : decompAct ket110 = ket111 := by decide
theorem decomp_ket111 : decompAct ket111 = ket110 := by decide

-- The decomposition's action is exactly the CCNOT action on every basis
-- state (by rewriting with the two action tables, not by re-deciding). --

theorem decomp_eq_ccnot_ket000 :
    decompAct ket000 = matVec matCCNOT ket000 := by rw [decomp_ket000, ccnot_ket000]
theorem decomp_eq_ccnot_ket001 :
    decompAct ket001 = matVec matCCNOT ket001 := by rw [decomp_ket001, ccnot_ket001]
theorem decomp_eq_ccnot_ket010 :
    decompAct ket010 = matVec matCCNOT ket010 := by rw [decomp_ket010, ccnot_ket010]
theorem decomp_eq_ccnot_ket011 :
    decompAct ket011 = matVec matCCNOT ket011 := by rw [decomp_ket011, ccnot_ket011]
theorem decomp_eq_ccnot_ket100 :
    decompAct ket100 = matVec matCCNOT ket100 := by rw [decomp_ket100, ccnot_ket100]
theorem decomp_eq_ccnot_ket101 :
    decompAct ket101 = matVec matCCNOT ket101 := by rw [decomp_ket101, ccnot_ket101]
theorem decomp_eq_ccnot_ket110 :
    decompAct ket110 = matVec matCCNOT ket110 := by rw [decomp_ket110, ccnot_ket110]
theorem decomp_eq_ccnot_ket111 :
    decompAct ket111 = matVec matCCNOT ket111 := by rw [decomp_ket111, ccnot_ket111]

-- The decomposition's column matrix: column j is its action on basis j.
-- It is proved equal to matCCNOT by closed computation (no 8x8 matMul). --

def colsToMat (cols : List (List AlgC)) : List (List AlgC) :=
  (List.range 8).map (fun i => cols.map (fun c => c.getD i 0))

def decompMat : List (List AlgC) :=
  colsToMat [decompAct ket000, decompAct ket001, decompAct ket010, decompAct ket011,
             decompAct ket100, decompAct ket101, decompAct ket110, decompAct ket111]

theorem decompMat_eq_ccnot : decompMat = matCCNOT := by decide

-- The decomposition computes NAND too (target initialized to |1⟩). --

theorem decomp_nand_00 : decompAct ket001 = ket001 := decomp_ket001
theorem decomp_nand_01 : decompAct ket011 = ket011 := decomp_ket011
theorem decomp_nand_10 : decompAct ket101 = ket101 := decomp_ket101
theorem decomp_nand_11 : decompAct ket111 = ket110 := decomp_ket111

end QCGates
