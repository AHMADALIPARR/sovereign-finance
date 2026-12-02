namespace Hermetic.Quantum {

    open Microsoft.Quantum.Canon;
    open Microsoft.Quantum.Intrinsic;

    operation BellState(register : Qubit[]) : Unit {
        H(register[0]);
        CNOT(register[0], register[1]);
    }

}
