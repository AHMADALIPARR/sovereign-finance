HERMETIC CRYSTALLIZATION

Phase 12 — Wolfram × Qλ Mathematical Frontend Execution

1. Mission

Execute the wolfram-q-lambda-frontend.md mandate as the next layer of
sovereign finance: Wolfram Language and quantum lambda calculus as
first-class mathematical research frontends, on top of the Phase 11
HERMETIC computational architecture.

The mandate was never executed as a phase. The native layers exist and
self-test, but no Wolfram Language was ever run, no Qλ program was ever
executed as a frontend, and the nine components were never integrated
as a unified frontend with receipts. This phase is that execution.

2. Execution status at phase start (measured)

Native layers (hermetic-crystallization/src/):

* symbolic.hpp (329 lines): SExpr trees over exact rationals, exact
  evaluation, simplification, differentiation. NOT Wolfram Language.
  Header states: no Wolfram toolchain exists on this machine; Wolfram
  interface pending toolchain.
* qlambda.hpp (283 lines): qubit registers as state vectors, unitary
  gates, Born-rule measurement, move-only handles (no-cloning at the
  type level). Amplitudes are machine doubles (classical simulation,
  NOT physical hardware). emit_qsharp produces real Q# source text;
  not compiled (dotnet unavailable).
* main.cpp: hermetic CLI (selftest, run, dis, emit-qsharp, hash,
  record). selftest_symbolic and selftest_qlambda run in the
  selftest harness.
* build.sh: g++ 13.3.0, C++17, standard library only, no Python.
  Selftest: 173 module checks passed, 0 failed (verified 2026-12-02
  in a copy; fixture checks need tests/fixtures/ present).
* emit-qsharp: produces qs/BellState.qs (valid Q# source, H + CNOT).
  Verified 2026-12-02 in a copy.

No .wl / .wls / .nb Wolfram Language files anywhere in the repo.

Toolchains absent (verified 2026-12-02):

* Wolfram / wolframscript: NONE
* dotnet (Q# compilation): NONE
* EasyCrypt: NONE
* patscc (ATS): NONE
* coqc: NONE (installed for Cloq 2026-12-02, wiped by VM replacement;
  reinstall when needed)
* fstar binary: present (~/workspace/.tools/fstar/)
* g++ 13.3.0: present

NaNd Sharp: no component exists in this tree.

3. Tier A — executable natively (no new toolchain)

* Qλ execution harness: a run path that takes a Qλ program, executes
  gates and measurement, and writes a receipt (deterministic seed,
  Born-rule probabilities, measurement outcomes).
* Symbolic execution harness: a run path that evaluates, simplifies,
  and differentiates a given symbolic expression and writes a receipt.
* Q# emission verification: emit_qsharp output checked for Q#
  syntax validity (textual); compilation remains blocked (dotnet).
* Coq theorems for the Qλ / symbolic layer (no-cloning, Born-rule
  probabilities sum to 1, symbolic evaluation correctness).
* F* array contracts for the Hermetic Array interface.
* Hermetic Array + P-machine integration (already exist; exercised
  through the frontend).

4. Tier B — blocked on toolchain (author decision)

* Wolfram Language: install Wolfram Engine, use Wolfram Cloud, or
  accept the native symbolic layer as the Wolfram-role implementation
  and mark Wolfram proper BLOCKED.
* Q# compilation: install dotnet.
* EasyCrypt: install EasyCrypt.
* ATS: install patscc.
* NaNd Sharp: no component exists in this tree; build it, or mark it
  out of scope for this phase.

5. Wolfram (symbolic frontend)

Wolfram supplies symbolic mathematical representations and independent
reference calculations.

Until a Wolfram toolchain exists, the native symbolic layer is the
Wolfram-role implementation, and no result is presented as a Wolfram
computation.

When a Wolfram toolchain is available, reference calculations run in
Wolfram Language and are compared against the native layer.

6. Qλ (quantum operational semantics)

Qλ supplies explicitly typed quantum operational semantics.

Qubit registers as state vectors, unitary gates, Born-rule
measurement, linear resource discipline (move-only handles,
no-cloning at the type level).

Classical simulation only; no simulation is classified as physical
hardware.

Q# is the quantum computational backend; lowering emits real Q#
source text.

7. Coq (foundational theorems)

Coq establishes foundational theorems for the frontend:

* No-cloning (move-only handles).
* Born-rule normalization (probabilities sum to 1).
* Symbolic evaluation correctness.
* Qλ operational semantics.

No Admitted.
No unsupported custom axioms.
No fabricated kernel receipts.

8. ATS (resource and typing constraints)

ATS enforces applicable resource and typing constraints:

* Memory ownership.
* Resource lifetime.
* Array dimensions.
* Stack discipline.
* Bounds checking.

Blocked on patscc; until installed, ATS constraints are documented
as obligations, not claimed as checked.

9. F* (array contracts)

F* verifies applicable array contracts (bounds preservation, shape
invariants, array correctness properties) for the Hermetic Array
interface.

10. Hermetic Array + P-machine (classical semantics)

Hermetic Array supplies canonical classical array semantics.

The P-machine supplies classical abstract machine semantics.

All admitted compiler frontends lower through documented intermediate
representations.

11. Q# (quantum backend)

Q# supplies the quantum computational backend.

Lowering from Qλ emits real Q# source text.

Compilation blocked on dotnet; emitted Q# is verified textually only.

12. NaNd Sharp (hardware-description semantics)

NaNd Sharp supplies hardware-description semantics.

No NaNd Sharp component exists in this tree. Its inclusion is a
scope decision for this phase (build it, or mark it out of scope).

13. EasyCrypt (veto)

EasyCrypt retains the veto over applicable cryptographic security
claims.

Blocked on EasyCrypt installation; until installed, cryptographic
claims are not admitted.

14. Domains (separation)

Maintain separate classical, quantum and post-quantum computational
domains.

Use independently validated standardized cryptographic implementations
for production authentication.

No symbolic result may be classified as a formal proof without
supporting verification.

No quantum simulation may be classified as physical hardware.

No cryptographic security property may be inferred solely from the
implementation language.

15. Evidence (I4 + Dylan OCTREE)

Preserve all source definitions, transformation receipts,
mathematical assumptions and verification obligations inside I4 and
the Dylan OCTREE.

Each frontend operation, theorem, and verification receipt receives
an inspectable node.

Display actual operational events only.

No hardcoded progress or synthetic production telemetry.

16. Phase 12 Acceptance

A frontend component is admitted only when its applicable semantic,
typing, numerical, and (where applicable) cryptographic obligations
are independently established.

Wolfram Language proper is admitted only when a Wolfram toolchain
executes reference calculations.

Qλ execution is admitted only when the execution harness runs with
deterministic receipts.

Q# is admitted only when emitted source compiles (dotnet) or is
explicitly marked text-only.

Preserve all historical debt.

Retain unresolved components outside the admitted production core.

Do not substitute experimental implementations for missing toolchains.

FINAL_DELIVERABLE=WOLFRAM_QLAMBDA_FRONTEND

Evidence or Silence.
