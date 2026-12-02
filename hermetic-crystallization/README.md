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
- `coq/` — foundational theories. Status: UNCHECKED (coqc unavailable).
- `ats/` — ATS dependent/linear typing. Status: UNCHECKED (atscc unavailable).
- `fst/` — F* array specifications. Status: UNCHECKED (fstar unavailable).
- `ec/` — EasyCrypt cryptographic specifications. Status: UNCHECKED
  (easycrypt unavailable). No security claim is made from these files.
- `qs/` — Q# quantum backend. Status: UNCHECKED (dotnet unavailable).
- `ledger/` — unified debt ledger, FCD ledger, construction events.
- `receipts/` — selftest receipt, evidence log, SHA256SUMS, SHA3-512SUMS.

## Build and test

```
./build.sh
./hermetic run tests/fixtures/arith.hao
./hermetic dis tests/fixtures/arrays.hao
./hermetic emit-qsharp
```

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
