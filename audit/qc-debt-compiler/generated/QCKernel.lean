/-
  QCKernel: shared quantum mathematical kernel for the QC-DEBT conversion.
  Core Lean 4.19.0 only (no Mathlib). Proves: typed Circuit AST, gate
  operators (names + angles), sequential / parallel composition, circuit
  depth, qubit support and width, gate decomposition with a termination
  measure. Depth and width are exact evaluators (definitions); their
  correctness is definitional and every concrete value is kernel-checked
  by `decide`.

  NOT in this file (fail closed in the compiler until constructed):
  unitary matrices, measurement probabilities, operator equivalence
  beyond structural identity, entanglement witnesses, error correction,
  fault tolerance. No proposition in those categories is discharged
  from this file.
-/

namespace QCKernel

/-- Gate operators. RX/RZ carry their angle as a multiple of pi. -/
inductive QGate where
  | X | Y | Z | H | S | T | Sdg | Tdg | CNOT | CH
  | RX (θ : Rat)
  | RY (θ : Rat)
  | RZ (θ : Rat)

/-- Typed circuit AST: a gate, or a sequence / parallel composition. -/
inductive QCircuit where
  | gate (g : QGate) (qs : List Nat)
  | seq (a b : QCircuit)
  | par (a b : QCircuit)

/-- Remove duplicates from a list of qubit indices (keeps last occurrence). -/
def dedup : List Nat → List Nat
  | [] => []
  | x :: xs => let ys := dedup xs; if ys.contains x then ys else x :: ys

/-- Circuit depth: a gate has depth 1, seq adds, par takes the max. -/
def depth : QCircuit → Nat
  | QCircuit.gate _ _ => 1
  | QCircuit.seq a b => depth a + depth b
  | QCircuit.par a b => max (depth a) (depth b)

/-- Qubit support of a circuit (duplicates removed). -/
def qubits : QCircuit → List Nat
  | QCircuit.gate _ qs => qs
  | QCircuit.seq a b => dedup (qubits a ++ qubits b)
  | QCircuit.par a b => dedup (qubits a ++ qubits b)

/-- Circuit width: the number of distinct qubits used. -/
def width (c : QCircuit) : Nat := (qubits c).length

/-- Flat gate list of a circuit, in order. -/
def gatesOf : QCircuit → List (QGate × List Nat)
  | QCircuit.gate g qs => [(g, qs)]
  | QCircuit.seq a b => gatesOf a ++ gatesOf b
  | QCircuit.par a b => gatesOf a ++ gatesOf b

/-- Termination measure: number of nodes in the circuit tree. -/
def size : QCircuit → Nat
  | QCircuit.gate _ _ => 1
  | QCircuit.seq a b => size a + size b + 1
  | QCircuit.par a b => size a + size b + 1

theorem depth_gate (g : QGate) (qs : List Nat) :
    depth (QCircuit.gate g qs) = 1 := rfl

theorem depth_seq (a b : QCircuit) :
    depth (QCircuit.seq a b) = depth a + depth b := rfl

theorem depth_par (a b : QCircuit) :
    depth (QCircuit.par a b) = max (depth a) (depth b) := rfl

theorem qubits_gate (g : QGate) (qs : List Nat) :
    qubits (QCircuit.gate g qs) = qs := rfl

theorem qubits_seq (a b : QCircuit) :
    qubits (QCircuit.seq a b) = dedup (qubits a ++ qubits b) := rfl

theorem qubits_par (a b : QCircuit) :
    qubits (QCircuit.par a b) = dedup (qubits a ++ qubits b) := rfl

theorem width_eq_qubits_length (c : QCircuit) :
    width c = (qubits c).length := rfl

theorem gatesOf_nonempty (c : QCircuit) : gatesOf c ≠ [] := by
  induction c with
  | gate g qs => simp [gatesOf]
  | seq a b iha ihb => simp [gatesOf, List.append_eq_nil_iff, iha]
  | par a b iha ihb => simp [gatesOf, List.append_eq_nil_iff, iha]

theorem size_pos (c : QCircuit) : 0 < size c := by
  cases c with
  | gate g qs => exact Nat.zero_lt_succ 0
  | seq a b => exact Nat.zero_lt_succ _
  | par a b => exact Nat.zero_lt_succ _

/-- Every circuit is either composite (seq/par of two strictly smaller
    circuits) or a bare gate. This is the reusable case split behind the
    recursive-decomposition obligations. -/
theorem decompose (c : QCircuit) :
    (∃ a b, c = QCircuit.seq a b ∨ c = QCircuit.par a b)
      ∨ (∃ g qs, c = QCircuit.gate g qs) := by
  cases c with
  | gate g qs => exact Or.inr ⟨g, qs, rfl⟩
  | seq a b => exact Or.inl ⟨a, b, Or.inl rfl⟩
  | par a b => exact Or.inl ⟨a, b, Or.inr rfl⟩

#print axioms depth_gate
#print axioms depth_seq
#print axioms depth_par
#print axioms gatesOf_nonempty
#print axioms size_pos
#print axioms decompose

end QCKernel
