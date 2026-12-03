# Hermetic Crystallization — development workspace

Continuous-construction workspace for the HERMETIC computational
architecture (Phase 11 mandate). This tree is the implementation, not a
proposal. It lives in scratch; it has NOT been pushed anywhere. Remote
delivery is blocked pending the owner's explicit push approval.

## Layout

- `src/` — C++17 implementation, standard library only, zero Python.
  `bits` (NAND algebra), `rational` (exact rationals), `array`
  (Hermetic Array), `pmachine` (first-principles P-machine, reference
  interpreter), `grammar` (lexer/parser/AST/lowering to P-code),
  `symbolic` (Wolfram-role symbolic frontend; native layer, NOT Wolfram
  Language), `qlambda` (quantum lambda calculus representation,
  simulation, Q# emission), `hw` (NAND circuits, registers, RAM,
  cycle-simulated P-machine core), `evidence` (SHA-256 + I4 evidence
  receipts), `debt` (unified debt ledger types), `main` (CLI driver).
- `tests/fixtures/` — `.hao` regression and negative fixtures.
- `tests/qlambda/` — Qλ programs (`.qlambda`) for `run-qlambda`.
- `tests/symbolic/` — symbolic programs (`.sym`) for `run-symbolic`.
- `coq/` — foundational theories. `QlambdaSymbolic.v` (Phase 12 Tier A)
  added; kernel-checked (Coq 8.18.0, `coqc` exit 0, `coqchk` zero
  axioms). Others: UNCHECKED (coqc unavailable).
- `ats/` — ATS dependent/linear typing. Status: UNCHECKED (atscc unavailable).
- `fst/` — F* array specifications. `HermeticArray.fst` VERIFIED
  (F* 2026.11.29); `GarnakQEC.fst` and `ImaginaryCodeGAN_QBase.fst`
  UNCHECKED (see Phase 12 Tier A receipt).
- `ec/` — EasyCrypt cryptographic specifications. Status: UNCHECKED
  (easycrypt unavailable). No security claim is made from these files.
- `qs/` — Q# quantum backend. Status: UNCHECKED (dotnet unavailable);
  `verify-qsharp` checks emitted/hand-written Q# textually only.
- `ledger/` — unified debt ledger, FCD ledger, construction events.
- `receipts/` — selftest receipt, evidence log, SHA256SUMS, SHA3-512SUMS.

## Build and test

```
./build.sh
./hermetic run tests/fixtures/arith.hao
./hermetic dis tests/fixtures/arrays.hao
./hermetic emit-qsharp
```

## Phase 12 — Wolfram × Qλ Frontend Execution (Tier A)

Executes the `wolfram-q-lambda-frontend.md` mandate. Charter:
`phase-12-charter.md`. Tier A runs natively with no new toolchain.

New commands (see `src/main.cpp`):

```
./hermetic run-qlambda tests/qlambda/bell.qlambda
./hermetic run-qlambda tests/qlambda/ghz.qlambda
./hermetic run-symbolic tests/symbolic/poly.sym
./hermetic run-symbolic tests/symbolic/rational.sym
./hermetic verify-qsharp qs/BellState.qs
./hermetic verify-qsharp qs/QuantumBackend.qs
```

- `run-qlambda` executes a Qλ program (`.qlambda`: `qubits`, `seed`,
  `H`/`X`/`RZ`/`CNOT`, `measure`) and writes a receipt to
  `receipts/qlambda-<name>-receipt.txt` (gates, final state amplitudes,
  total probability, measurement outcomes, Q# sha256).
- `run-symbolic` executes a symbolic program (`.sym`: `expr`,
  `env`, `diff`) and writes a receipt to
  `receipts/symbolic-<name>-receipt.txt` (input, simplified form,
  derivative, exact value at the environment; simplify is
  cross-checked against the input value).
- `verify-qsharp` checks an emitted or hand-written Q# file textually
  (namespace, opens, operation, gate lines, balanced braces) and writes
  a receipt to `receipts/qsharp-verify-<name>-receipt.txt`.
  Compilation remains blocked (dotnet unavailable).

Measured (2026-12-02, in a copy): selftest 173 module checks + 5
fixtures PASS; `run-qlambda` Bell (measurements agree, collapsed to
|00>) and GHZ (measurements agree, collapsed to |111>) PASS;
`run-symbolic` poly (3x^2+1 at x=2 is 13, derivative 6x is 12) and
rational (1/2+1/3 = 5/6) PASS; `verify-qsharp` BellState.qs (2 gates)
and QuantumBackend.qs (4 gates) PASS.

F* (`fst/`): `HermeticArray.fst` VERIFIED with F* 2026.11.29
(bounds preservation, shape invariants, array correctness).
`GarnakQEC.fst` and `ImaginaryCodeGAN_QBase.fst` remain UNCHECKED
(their `List.map` effect and `mk_bits` termination need restructuring
of the dropped code; see the Phase 12 Tier A receipt).

Coq (`coq/`): `QlambdaSymbolic.v` added (symbolic correctness,
Born-rule normalization, X/CNOT norm preservation, no-cloning).
Kernel-checked (Coq 8.18.0, `coqc` exit 0, `coqchk` zero axioms).

## Honest limits (also registered in ledger/)

- The P-machine here is first-principles. The authentic Cory
  P-machine model was not recovered; no location for it was found.
- No Wolfram toolchain exists on this machine; the symbolic frontend is
  a native exact layer, not Wolfram Language.
- Coq, ATS, F*, EasyCrypt, dotnet and APL are unavailable; their files
  are written theory/specification with status UNCHECKED, never claimed
  verified.
- The hardware layer is simulation against the abstract machine spec,
  not synthesized or physical hardware.
- Quantum state here is classical simulation, not physical hardware.
