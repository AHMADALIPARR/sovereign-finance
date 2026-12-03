# PHASE 11.B — ML / VO / SCHEME HERMETIC COMPILER

Charter. Parent commit: `0165253d962fff6105a1a65393a291c4b9d0e764`
(`README: math notation, PR #8 (Hermetic Crystallization), Cloq v0.1`,
2026-12-02). Remote main verified by fresh clone, 2026-12-02 14:27 PST.
Branch for this work (local, unpushed): `phase-11b`.

MISSION = PROOF_CARRYING_COMPUTATIONAL_ARCHITECTURE

## 1. Scope

Extend the Sovereign Finance repository and the Hermetic Crystallization
Phase 11 architecture through a native ML compiler, an independent Scheme
semantic engine, and kernel-checked Coq proof objects.

Do not create a parallel architecture that duplicates or bypasses the
existing P-machine. Every admitted compiler frontend lowers through
documented intermediate representations to the actual P-machine
instruction set in `hermetic-crystallization/src/pmachine.hpp`.

Phase 11.B introduces new obligations under the PH11B namespace. It does
not retroactively discharge Phase 11 obligations or DRILL-002 obligations.
DRILL-002 is terminally UNRESOLVED (11 of 17 discharged, 6 locked
residual); that verdict stands. BLACK BOX evidence, frozen originals and
residual debt are preserved untouched.

## 2. Repository reconnaissance (2026-12-02 14:27 PST, fresh clone)

Parent: `0165253d962fff6105a1a65393a291c4b9d0e764`, tree clean, 0
uncommitted changes at recon time.

Inspected:

| Path | What was read | State |
| --- | --- | --- |
| `hermetic-crystallization/phase-11-charter.md` | 15-section Phase 11 charter | Read in full |
| `hermetic-crystallization/src/pmachine.hpp` | P-machine, 29 ops, limits, failures | Read in full |
| `hermetic-crystallization/src/grammar.hpp` | Lexer/parser/CodeGen v1+v2 | Read in full |
| `hermetic-crystallization/src/rational.hpp` | Exact rational, int64-checked | Read in full |
| `hermetic-crystallization/src/array.hpp` | Array algebra, bounds-checked | Read in full |
| `hermetic-crystallization/src/common.hpp` | checked_add/sub/mul/neg (__int128) | Read in full |
| `hermetic-crystallization/src/main.cpp` | Driver: selftest/run/dis/hash/record | Read in full |
| `hermetic-crystallization/build.sh` | g++ -std=c++17 -O2 -Wall -Wextra -Werror | Read in full |
| `hermetic-crystallization/coq/` | HermeticArith/Bool/Evidence/Stack.v | 38 theorems written, 0 kernel-verified, status UNCHECKED |
| `hermetic-crystallization/ledger/` | CONSTRUCTION-EVENTS/FCD/UNIFIED-DEBT.jsonl | Present |
| `quantabeta-core-port/ocaml/` | 18 .ml files + Makefile (ocamlopt) | Present, no build artifacts |
| `cloq/` | q/, coq/Cloq.v, tools/, tests/, SHA256SUMS | check_sound kernel-checked on this host 2026-12-02 (coqc 8.18.0) |
| `coq/` | 15 finance theories (LedgerConservation, DoubleEntry, RoundingBounds, ...) | Present |
| `audit/proof-debt.jsonl` | 6,123 lines; tail FAB-014..FAB-018 open | Present, untouched |
| `voxel/hb_octree_recall.c` | Dylan OCTREE evidence model on disk | Only octree artifact found in-repo |

## 3. The P-machine target (as read, not as assumed)

`hermetic::Machine`: memory 4096 cells, value stack max 1024, call
stack max 256, default step limit 100000. Deterministic. Failure
classes: None, StackUnderflow, StackOverflow, DivByZero, BadAddress,
BadJump, CallUnderflow, StepLimit, NotHalted, ArithOverflow.

Instructions (29): LIT LOD STO ADD SUB MUL DIV MOD NEG EQ NE LT LE GT
GE JMP JZ CALL RET HALT PRINT DUP DROP SWAP ALOAD ASTORE ALEN.

Arithmetic is checked int64: ADD/SUB/MUL overflow fails closed with
ArithOverflow; DIV/MOD by zero fails closed with DivByZero;
INT64_MIN / -1 and INT64_MIN % -1 fail closed with ArithOverflow.
Division and remainder follow C++ truncating semantics (sign of the
dividend). Arrays live in memory as mem[base] = length followed by
elements; ALOAD/ASTORE/ALEN are bounds-checked including the FRACTURE
fix against forged length cells.

The grammar (v1+v2) surface: `let x = e;`, `x = e;`, `print e;`,
`return e;`, `fn name(params) { ... }` with the v2 calling convention
(caller pushes arguments in order; callee prologue pops them into
parameter slots in reverse order; `return expr` leaves the value and
RETs; no recursion — statically allocated slots). Scalar slots 0..99;
array blocks allocated from cell 100. Builtins: `len(a)`, `sum(a)`.
Source locations are preserved on every instruction (Instr.line).

## 4. The admitted source subset

The ML compiler, the Scheme engine, and the Coq semantics all cover
the same explicitly defined subset, and nothing outside it:

- int64 literals (checked at lex time; overflow rejected)
- variables (lexical scope; undefined variable rejected)
- unary minus, binary `+ - * / % == != < <= > >=`
- array literals `[e, ...]`, indexing `a[i]`, `len(a)`, `sum(a)`
- `let`, assignment, `print`, `return`
- non-recursive functions with the v2 calling convention

Unsupported constructs (recursion, closures as values, macros,
floating-point literals, strings, I/O beyond `print`) are rejected with
an explicit error. They are not silently faked, and they do not enter
the admitted subset.

## 5. ML compiler (OCaml, stdlib only, zero dependencies)

`phase-11b/ml/`: ast (source AST + P-machine instruction type +
lexer/parser for the subset), types (checker: TInt/TBool/TArr/TFn),
effects (effect classification + exact stack-depth analysis over the
control-flow graph), int64_checked (checked int64 ops with the exact
P-machine failure semantics), ir (typed IR + slot allocation + IR
checks), lowering (deterministic lowering to the 29 P-machine ops,
mirroring grammar.hpp CodeGen), normalize (semantics-preserving
constant folding over closed literals only), obligations (PH11B
obligation generation), certificate (abstract `Checked.t` type: a raw
instruction list cannot be confused with an admitted artifact;
verification re-compiles and compares), cloq_bridge (KSB+ big-endian
FP64 words, exact-integer residual verification).

ML type checking is not a substitute for Coq proofs. The compiler's
own correctness claim is carried by the Coq theories in §7 and by the
differential harness in §9, not by the type checker.

## 6. Scheme semantic engine (pinned Racket)

`phase-11b/scheme/`: grammar (S-expression grammar + validation;
external S-expressions are data, never evaluated), environment
(lexical frames), lambda (closures), hygiene (capture-avoiding
substitution, fresh names), arithmetic (exact integer/rational with
int64 bounds), pmachine (a P-machine in Scheme mirroring pmachine.hpp:
same instructions, same failure classes, same limits, fuel-bounded),
evaluator (reference evaluator, explicit left-to-right call-by-value
order, failures as values), reference (entry point: evaluates a
program with the reference evaluator and with the Scheme P-machine
after Scheme-side lowering, and compares canonical results).

Scheme is an independent semantic reference, not a wrapper around the
ML or C++ implementation. Unsupported Scheme constructs remain outside
the admitted subset.

## 7. Coq foundational reconstruction

`phase-11b/coq/`: MachineState (Z-based state; int64 bounds as
explicit predicates — bounded arithmetic is never silently replaced
with unbounded integers), Int64Semantics (checked ops as `option Z`
with the Some/None correspondence lemmas), TypedIR (source AST,
types, typing judgment), SchemeSemantics (fuel-bounded big-step
evaluation mirroring the Scheme evaluator), OperationalSemantics
(fuel-bounded P-machine step function over the full 29-op set),
CompilerCorrectness (compiler for the arithmetic-expression subset +
the stack-correctness theorem, proved by induction on expressions),
TranslationValidation (recompile-and-compare checker + soundness),
FinanceRefinement (ledger conservation, double-entry, rounding
bounds, present value, portfolio variance over exact integers),
CloqBridge (bridge check + soundness, mirroring cloq/coq/Cloq.v),
Admission (the Admit predicate and gate), Extraction (extraction
directives for the verified kernel).

The existing `hermetic-crystallization/coq/` model is a natural-number
stack (HermeticStack.v: Push/Add/Halt over `list nat`). It is
insufficient for the signed-int64 production implementation, which is
why MachineState.v is built on Z with explicit bounds. The Phase 11.B
theories are self-contained (one _CoqProject, one namespace) and do
not depend on the older unchecked theories; the extension relationship
is documented, not assumed.

Compiler correctness is proved for the arithmetic-expression subset
first. The admitted subset is extended only when additional
obligations are discharged.

## 8. VO kernel admission

Pinned coqc: **8.18.0** (the version that kernel-checked
cloq/coq/Cloq.v on this host, 2026-12-02). Requirements: fresh
compilation, successful dependency resolution, `coqchk` of the
admitted library closure, `Print Assumptions` for exported theorems,
exact source and object hashes, recorded module namespace and
dependency graph, raw compiler and kernel-check logs. No Admitted. No
unsupported axioms. No fabricated proof receipts. No reused stale .vo
objects. No unverified extraction substitutions. Coq extraction, the
OCaml compiler, and external runtime interfaces are explicit trusted
dependencies unless their correspondence is independently established.

**Tooling status on this host — CORRECTED 2026-12-02 (observed by direct
execution, supersedes the 14:27 PST recon-time conclusion):** `coqc` /
`coqchk` **8.18.0 PRESENT** (`/usr/bin/coqc`, compiled with OCaml 4.14.1);
`ocamlc` / `ocamlopt` **4.14.1 PRESENT** (`/usr/bin/ocamlc`); `g++`
**13.3.0 PRESENT**; `guile` **3.0.9 PRESENT** (`/usr/bin/guile`);
`racket` MISSING (the pinned path `~/workspace/.tools/racket/bin/racket`
is a broken symlink to `/usr/bin/racket`, target absent). Nothing was
installed for this phase.

Consequence, recorded honestly: the Coq leg ran for real — all 11
theories compile (`coqc -Q . Phase11B`), `coqchk` passes 6/6 modules
with zero axioms, `Print Assumptions` is closed on all 33 admitted
theorems, and extraction generated real OCaml. The OCaml leg ran for
real — all 10 modules compile (`ocamlc -c`); the driver/run leg is
recorded in the receipts. The Scheme leg ran for real too — corrected
2026-12-02: `racket` **8.10 IS present** (`/usr/bin/racket`); the
broken symlink was never the system binary, and the recon-time
"racket absent" note was stale. `racket scheme/reference.scm` exits 0
with **8/8 cases PASS**, after fixing three genuine source defects
(one excess `)` each in the ALOAD and ASTORE clauses of
`pmachine.scm`, and binary `-` rejected by the `valid-expr?`
validator in `grammar.scm`) plus one test defect (the precedence case
used `/` where the subset spells `div`). PH11B-SCM-001 is ADMIT;
see `receipts/scheme-run-2026-12-02.log`. `verify.sh` checks for each
toolchain, runs every leg that can run, and records the others as
NOT_RUN with the exact reason instead of marking them operational.
The C++ P-machine leg (g++ 13.3.0) runs for real, and its results are
measured runs.

## 9. CLOQ integration

The ML compiler generates typed numerical requests; `q` computes
numerical candidates; Coq checks numerical certificates. Preserved:
KSB+ canonical binary representation, big-endian FP64 words, original
numerical request bytes, candidate response bytes, independent
exact-integer residual verification, the existing Coq numerical
acceptance contracts (`check_sound` in cloq/coq/Cloq.v). Scheme
independently decodes supported finite binary64 values into exact
dyadic rationals. Forward-error accuracy is never claimed from
backward-error bounds alone. Numerical certificates never override
financial conservation or settlement invariants.

## 10. Sovereign financial refinement

Admitted compiler operations connect to the existing financial
theories in `coq/` (LedgerConservation, DoubleEntry, Settlement,
RoundingBounds, NetPresentValue, PortfolioVariance). Priorities:
ledger conservation, double-entry accounting, settlement consistency,
rounding bounds, present-value computation, portfolio variance,
exposure constraints. Exact monetary accounting is separated from
approximate numerical analytics. Any FP64-to-ledger conversion
requires an explicit rounding contract and independently checked
conservation conditions. No floating-point uncertainty enters exact
balance accounting without a formal conversion policy.

## 11. Independent cross-runtime verification

For every supported source program, compare: (A) Scheme reference
evaluation, (B) ML interpreter evaluation, (C) C++ P-machine
evaluation, (D) Coq semantic evaluation, (E) CLOQ numerical
certification where applicable. Compare canonical observable results
and classified failures. Adversarial fixtures cover: integer
boundaries, arithmetic overflow, division by zero, negative division
and remainder, invalid memory addresses, stack exhaustion, invalid
jumps, array bounds, variable capture, unsupported expressions,
nontermination under bounded fuel, corrupted binary certificates, and
correct CRC with incorrect numerical answers.

Cross-runtime agreement is runtime evidence, not proof of general
semantic equivalence. A divergence is a finding, recorded in the
ledger; it is never smoothed over.

## 12. Proof-debt gate

Obligations use the PH11B namespace. Every obligation carries its
exact proposition, source path, dependencies, evidence class,
acceptance criteria, and current verdict. ADMIT: all applicable
obligations independently established. REJECT: a demonstrated
violation or counterexample. ACTIVE: the obligation is open and
being worked (insufficient proof, unavailable tooling, unsupported
semantics, or missing evidence — none of these is a terminal state).
Per ADR-000, no obligation is deleted, substituted, deferred, or
closed by evidence for a different proposition; a residual left by
a conditional proof is a separate ACTIVE obligation of its own.
Compilation failure is not automatically mathematical falsity. Proof
debt is never discharged through mock features, generated success
strings, or unsupported tool availability claims.

## 13. Delivery

`hermetic-crystallization/phase-11b/` holds the ML implementation,
the Scheme reference implementation, the Coq theories, the generated
directories (`generated/vo/` holds the fresh .vo objects produced by
the 2026-12-02 build; `generated/extracted/` holds the real Coq
extraction output), the differential test harness, the reproducible
build (Makefile, verify.sh), the source and dependency manifests, this
charter, the exhaustive README, the PH11B proof-debt ledger, and the
actual verification receipts. Integration points: the Hermetic admission
architecture and the Dylan OCTREE evidence model (on-disk: only
`voxel/hb_octree_recall.c`; the octree evidence for Phase 11.B is
recorded as ledger entries, not as rendered octree nodes, until the
octree tooling is present).

Remote delivery follows the existing repository authorization policy:
no push without Ahmad's explicit approval of the exact contents.
After any authorized push, the remote commit is read back and
verified.

FINAL_DELIVERABLE = PHASE_11B_HERMETIC_ML_VO_SCHEME

EVIDENCE OR SILENCE.
