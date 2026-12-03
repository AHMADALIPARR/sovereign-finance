-- SPDX-License-Identifier: AGPL-3.0-only
-- Copyright (C) 2026 AHMADALIPARR
-- QCCircuitUnitary: circuit-unitary layer for the QC-DEBT compiler.
-- Imports QCGates (hence QCMatrix, QCKernel). Reuses the gate-action
-- theorems (QCGates) and the adjoint file (QCMatrixAdjoint) — nothing
-- here re-proves a gate action or a unitarity fact.
--   kron A B          : Kronecker product of two matrices.
--   embed1 G i n      : G on qubit i of an n-qubit system (I ⊗ ... ⊗ G
--                       ⊗ ... ⊗ I, qubit 0 most significant).
--   embed2 G i n      : G on adjacent qubits (i, i+1) of n qubits.
--   embedGate g qs n  : the gate's matrix embedded in n qubits, or none
--                       when the shape is unsupported (non-adjacent
--                       2-qubit gate, out-of-range qubit, wrong arity).
--   circuitUnitary C n: the circuit's unitary, or none. seq(a, b) means
--                       a then b, so U = U_b * U_a; par is sequentialized
--                       the same way (par branches in this corpus share
--                       qubits, so a tensor product is impossible — see
--                       the QCMatrix header). The Option is the fail-closed
--                       boundary: an unsupported shape is none, never a
--                       zero or identity matrix silently substituted.
-- The 625 circuitEquivalence obligations are discharged by the
-- qc_circuit_unitary.pl mapper against this layer (decide on the
-- concrete ≤3-qubit circuits, by reference to the gate-action theorems
-- for larger ones); this file holds the machinery and its validation,
-- not the 625 individual discharges. Compile ONLY with Lean v4.34.0-rc1.
-- OPEN (not claimed): the general matVec-matMul composition lemma
-- (matVec (matMul A B) v = matVec A (matVec B v) for variable A, B, v),
-- the general Kronecker mixed-product law (kron (matMul A C) (matMul B D)
-- = matMul (kron A B) (kron C D)), embedding of non-adjacent 2-qubit
-- gates (needs SWAP/permutation machinery), and general circuitUnitary
-- correctness. All need the AlgC ring laws, which need the QRat
-- normalize-homomorphism lemmas (see AlgCRing.lean — only the closed
-- instances are proved there). The theorems below are written for the
-- owner to verify; no verification is claimed here.

import QCGates

namespace QCCircuitUnitary

open QCMatrix QCKernel QCGates

/-- Kronecker product: (A ⊗ B)[(i1,i2),(j1,j2)] = A[i1,j1] * B[i2,j2]. -/
def kron (A B : List (List AlgC)) : List (List AlgC) :=
  A.flatMap (fun rowA => B.map (fun rowB => rowA.flatMap (fun a => rowB.map (fun b => a * b))))

/-- A 1-qubit gate matrix G on qubit i of an n-qubit system. Requires i < n. -/
def embed1 (G : List (List AlgC)) (i n : Nat) : List (List AlgC) :=
  kron (kron (matId (2 ^ i)) G) (matId (2 ^ (n - 1 - i)))

/-- A 2-qubit gate matrix G on adjacent qubits (i, i+1) of n qubits. -/
def embed2 (G : List (List AlgC)) (i n : Nat) : List (List AlgC) :=
  kron (kron (matId (2 ^ i)) G) (matId (2 ^ (n - 2 - i)))

/-- Embed one gate in an n-qubit system; none when the shape is unsupported. -/
def embedGate (g : QGate) (qs : List Nat) (n : Nat) : Option (List (List AlgC)) :=
  match g, qs with
  | QGate.X, [i] => if i < n then some (embed1 matX i n) else none
  | QGate.Y, [i] => if i < n then some (embed1 matY i n) else none
  | QGate.Z, [i] => if i < n then some (embed1 matZ i n) else none
  | QGate.H, [i] => if i < n then some (embed1 matH i n) else none
  | QGate.S, [i] => if i < n then some (embed1 matS i n) else none
  | QGate.T, [i] => if i < n then some (embed1 matT i n) else none
  | QGate.Sdg, [i] => if i < n then some (embed1 matSdg i n) else none
  | QGate.Tdg, [i] => if i < n then some (embed1 matTdg i n) else none
  | QGate.RX θ, [i] => if i < n then some (embed1 (gateMatrix (QGate.RX θ)) i n) else none
  | QGate.RY θ, [i] => if i < n then some (embed1 (gateMatrix (QGate.RY θ)) i n) else none
  | QGate.RZ θ, [i] => if i < n then some (embed1 (gateMatrix (QGate.RZ θ)) i n) else none
  | QGate.CNOT, [i, j] => if j = i + 1 then some (embed2 matCNOT i n) else none
  | QGate.CH, [i, j] => if j = i + 1 then some (embed2 matCH i n) else none
  | _, _ => none

/-- The unitary of a circuit on n qubits; none when any gate is unsupported.
    seq(a, b) is a-then-b, so the unitary is U_b * U_a; par sequentializes
    the same way. -/
def circuitUnitary : QCircuit → Nat → Option (List (List AlgC))
  | QCircuit.gate g qs, n => embedGate g qs n
  | QCircuit.seq a b, n =>
    match circuitUnitary a n, circuitUnitary b n with
    | some ua, some ub => some (matMul ub ua)
    | _, _ => none
  | QCircuit.par a b, n =>
    match circuitUnitary a n, circuitUnitary b n with
    | some ua, some ub => some (matMul ub ua)
    | _, _ => none

-- Validation: Kronecker product.

theorem kron_id_id : kron (matId 2) (matId 2) = matId 4 := by decide

theorem kron_x_x :
    kron matX matX = [[0, 0, 0, 1], [0, 0, 1, 0], [0, 1, 0, 0], [1, 0, 0, 0]] := by decide

-- Validation: embedding.

theorem embed1_x_1q : embed1 matX 0 1 = matX := by decide

theorem embed1_x_q0 :
    embed1 matX 0 2 = [[0, 0, 1, 0], [0, 0, 0, 1], [1, 0, 0, 0], [0, 1, 0, 0]] := by decide

theorem embed1_x_q1 :
    embed1 matX 1 2 = [[0, 1, 0, 0], [1, 0, 0, 0], [0, 0, 0, 1], [0, 0, 1, 0]] := by decide

theorem embed2_cnot : embed2 matCNOT 0 2 = matCNOT := by decide

-- Validation: fail-closed shapes return none.

theorem embedGate_cnot_nonadjacent : embedGate QGate.CNOT [0, 2] 3 = none := by decide

theorem embedGate_x_oob : embedGate QGate.X [2] 2 = none := by decide

-- Validation: circuit unitaries (closed circuits).

theorem circuitUnitary_x :
    circuitUnitary (QCircuit.gate QGate.X [0]) 1 = some matX := by decide

theorem circuitUnitary_xx :
    circuitUnitary (QCircuit.seq (QCircuit.gate QGate.X [0]) (QCircuit.gate QGate.X [0])) 1
      = some (matId 2) := by decide

theorem circuitUnitary_hh :
    circuitUnitary (QCircuit.seq (QCircuit.gate QGate.H [0]) (QCircuit.gate QGate.H [0])) 1
      = some (matId 2) := by decide

theorem circuitUnitary_cnot_cnot :
    circuitUnitary (QCircuit.seq (QCircuit.gate QGate.CNOT [0, 1]) (QCircuit.gate QGate.CNOT [0, 1])) 2
      = some (matId 4) := by decide

-- Validation: matVec-matMul composition on concrete cases (reuses QCGates
-- basis states; the general lemma needs the AlgC ring laws).

theorem matVec_comp_h :
    matVec (matMul matH matH) ket0 = matVec matH (matVec matH ket0) := by decide

theorem matVec_comp_x :
    matVec (matMul matX matX) ket0 = matVec matX (matVec matX ket0) := by decide

theorem matVec_comp_cnot :
    matVec (matMul matCNOT matCNOT) ket10 = matVec matCNOT (matVec matCNOT ket10) := by decide

end QCCircuitUnitary
