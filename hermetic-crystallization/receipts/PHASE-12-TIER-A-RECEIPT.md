# Phase 12 Tier A receipt — Wolfram × Qλ Frontend Execution

Date: 2026-12-02. Charter: `phase-12-charter.md`. Mandate:
`wolfram-q-lambda-frontend.md` (never executed as a phase before this).

Tier A = executable natively, no new toolchain. All measurements below
were run in a copy of this tree (build artifacts and receipts from the
copy are not committed); the source changes are the deliverable.

## 1. Qλ execution harness (`src/main.cpp`, `run-qlambda`)

New command: `hermetic run-qlambda <file.qlambda>`.
Program format (one instruction per line, `#` comments):
`qubits N` (1..10, required), `seed S` (SplitMix64, default 0),
`H q` / `X q` / `RZ q theta` / `CNOT c t`, `measure q`.
Writes `receipts/qlambda-<name>-receipt.txt` (gates, final state
amplitudes and probabilities, total probability, measurement outcomes,
Q# sha256, verdict).

Fixtures: `tests/qlambda/bell.qlambda`, `tests/qlambda/ghz.qlambda`.

Measured:
- Bell (H 0, CNOT 0 1, seed 42): measurements agree (0, 0), final
  state collapsed to |00> prob 1, total probability 1. PASS.
- GHZ (H 0, CNOT 0 1, CNOT 1 2, seed 7): measurements agree (1, 1, 1),
  final state collapsed to |111> prob 1, total probability 1. PASS.

## 2. Symbolic execution harness (`src/main.cpp`, `run-symbolic`)

New command: `hermetic run-symbolic <file.sym>`.
Program format: `expr <wolfram-style expression>` (required),
`env <var> = <integer | Rational[p, q]>`, `diff <var>`.
Writes `receipts/symbolic-<name>-receipt.txt` (input, simplified form,
derivative, exact value at the environment; the simplified value is
cross-checked against the input value, and a mismatch fails closed).

Fixtures: `tests/symbolic/poly.sym`, `tests/symbolic/rational.sym`.

Measured:
- poly (3x^2+1, x=2, diff x): value 13, derivative 6x, derivative at
  x=2 is 12, simplified value 13. PASS.
- rational (1/2+1/3): value 5/6, simplified 5/6. PASS.

## 3. Q# emission verification (`src/main.cpp`, `verify-qsharp`)

New command: `hermetic verify-qsharp <file.qs>`.
Textual check only (dotnet unavailable, so no compilation): namespace,
opens, operation header, gate lines (H/X/Rz/CNOT), general Q#
statements (for/mutable/set/let/return/use/@EntryPoint/operation
calls), balanced braces, no unknown statements.
Writes `receipts/qsharp-verify-<name>-receipt.txt`.

Measured:
- `qs/BellState.qs` (emitted): 2 gates. PASS.
- `qs/QuantumBackend.qs` (hand-written): 4 gates. PASS.

## 4. Full selftest (regression)

`./hermetic selftest`: 173 module checks passed, 0 failed;
5 fixture checks passed, 0 failed; verdict PASS.
Build: `g++ -std=c++17 -O2 -Wall -Wextra -Werror`, exit 0, no warnings.

## 5. F* array contracts (`fst/`)

Tool: F* 2026.11.29 (`~/workspace/.tools/fstar/fstar/bin/fstar.exe`),
invocation `fstar.exe --cache_dir fstar-cache <file>`.

- `fst/HermeticArray.fst` — VERIFIED. "All verification conditions
  discharged successfully." Fix: `sum` reimplemented by recursion on
  an index (`sum_from`, explicit `decreases (n - i)`) instead of
  slicing, so no implicit length has to be inferred.
- `fst/GarnakQEC.fst` — UNCHECKED. Fixed so far: added missing
  `module GarnakQEC`; `List.exists` -> `existsb` (`exists` is an F*
  keyword); `Char.code` -> `FStar.Char.int_of_char` (no `Char.code`
  in this F* version); `String.get` -> `String.index` (`get` is EXN,
  `index` is Tot); `simple_hash` given `decreases (String.length s)`.
  Remaining: `syndrome_to_string` computes effect `FStar.All.ALL`
  (from `List.map`) against its `Tot` annotation. Needs restructuring
  of the dropped code; not an array contract.
- `fst/ImaginaryCodeGAN_QBase.fst` — UNCHECKED. Fixed so far: added
  missing `module ImaginaryCodeGAN_QBase`; `List.exists` -> `existsb`;
  `Char.code` -> `FStar.Char.int_of_char` (3 sites);
  `String.get` -> `String.index` (3 sites); `mod` -> `%` (`mod` is
  not an F* operator, 2 sites); `simple_hash` given
  `decreases (String.length s)`. Remaining: `encode_imag` / `mk_bits`
  computes effect `FStar.All.ALL` against its `Tot` annotation
  (`mk_bits` recurses on `int`, so termination is not provable).
  Needs restructuring of the dropped code; not an array contract.

## 6. Coq theorems (`coq/QlambdaSymbolic.v`)

New file: `coq/QlambdaSymbolic.v` (rational amplitudes, QArith, no
real-number axioms, no Admitted, no custom axioms).
- Symbolic correctness: `simplify_correct` (simplify preserves
  `seval`); `sdiff_pow` (power rule as an evaluation equality);
  `sdiff_add` (derivative linearity).
- Born rule: `born_normalized` (probabilities sum to 1);
  `gate_x_preserves_norm`, `gate_cnot_preserves_norm`.
- No-cloning: `no_cloning` (no linear map clones both |0> and the
  rational state (3/5)|0> + (4/5)|1>; proof by the |01> amplitude,
  0 vs 12/25).

Status: KERNEL-CHECKED. Coq 8.18.0 (reinstalled via apt after VM
replacement wiped it). `coqc coq/QlambdaSymbolic.v` exit 0;
`coqchk` "Modules were successfully checked", **Axioms: <none>**.
No Admitted, no sorry, no custom axioms. The `simplify_correct`
proof uses `setoid_rewrite` (Qeq) with `cbn [simplify]` before the
case split so the `simplify` match reduces; the `no_cloning` proof
normalizes `r2` components with `Qred` (Qplus/Qmult do not normalize:
15/25 == 3/5 but 15/25 <> 3/5 as Qmake, which broke plain = on r2)
and extracts the |01> component with an `r2_snd` projection.

## 7. Tier B (blocked, author decision)

Unchanged from the charter: Wolfram Language (no toolchain),
Q# compilation (dotnet), EasyCrypt, ATS (patscc), NaNd Sharp (no
component in this tree). No toolchain was installed for Tier A
except the coqc reinstall (apt, same as the earlier Cloq check).
