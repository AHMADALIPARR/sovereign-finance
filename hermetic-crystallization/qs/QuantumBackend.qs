// Hermetic Crystallization — Q# quantum backend.
// Status: UNCHECKED (dotnet unavailable on this machine).
// Real Q# source for the quantum backend: Bell state, GHZ preparation,
// and measurement. This is simulation-target source; it is not
// physical hardware and has not been compiled here.

namespace Hermetic.Quantum {

    open Microsoft.Quantum.Canon;
    open Microsoft.Quantum.Intrinsic;
    open Microsoft.Quantum.Measurement;

    /// Prepare a Bell state on two qubits: (|00> + |11>) / sqrt(2).
    operation BellState (register : Qubit[]) : Unit {
        H(register[0]);
        CNOT(register[0], register[1]);
    }

    /// Prepare an n-qubit GHZ state on the register.
    operation PrepareGHZ (register : Qubit[]) : Unit {
        H(register[0]);
        for i in 1 .. Length(register) - 1 {
            CNOT(register[i - 1], register[i]);
        }
    }

    /// Measure every qubit in the register, returning classical results.
    operation MeasureAll (register : Qubit[]) : Result[] {
        mutable results = [];
        for q in register {
            set results += [M(q)];
        }
        return results;
    }

    /// Entry point: Bell state on two qubits, then measure and reset.
    @EntryPoint()
    operation Main () : Result[] {
        use register = Qubit[2];
        BellState(register);
        let results = MeasureAll(register);
        ResetAll(register);
        return results;
    }
}
