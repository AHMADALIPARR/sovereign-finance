# PHASE 11.B — ML / VO / SCHEME HERMETIC COMPILER

MISSION = PROOF_CARRYING_COMPUTATIONAL_ARCHITECTURE

Extend the Sovereign Finance repository and the Hermetic Crystallization
Phase 11 architecture through a native ML compiler (OCaml), an
independent Scheme semantic engine (Racket), and kernel-checked Coq
proof objects — lowering to the **existing P-machine**, never a
parallel architecture that bypasses it.

Parent commit: `0165253d962fff6105a1a65393a291c4b9d0e764`
(`README: math notation, PR #8 (Hermetic Crystallization), Cloq v0.1`).
Branch: `phase-11b` (local; no push without Ahmad's explicit approval
of the exact contents). Charter: `../phase-11b-charter.md`.

Phase 11.B introduces new obligations under the PH11B namespace. It
does **not** retroactively discharge Phase 11 obligations or DRILL-002
obligations (DRILL-002 is terminally UNRESOLVED: 11 of 17 discharged,
6 locked residual). BLACK BOX evidence, frozen originals and residual
debt are preserved untouched.

## What actually ran (2026-12-02)

| Leg | Result |
| --- | --- |
| Coq: 11 theories compile (`coqc -Q . Phase11B`) | **11/11, exit 0** |
| coqchk of the 5 admitted closures | **5/5 PASS, Axioms: `<none>`** |
| Print Assumptions on 7 admitted theorems | **7/7 closed under the global context** |
| OCaml: 10 compiler modules compile (`ocamlc -c`) | **10/10, exit 0** |
| Differential harness (ML compile → C++ P-machine) | **20/20 fixtures PASS** |
| C++ P-machine baseline (`./hermetic selftest`) | **173/0 module checks, 5/5 fixtures, PASS** |
| Coq extraction | **real output: `generated/extracted/phase11b.ml` + `.mli`** |
| Scheme reference engine | **8/8 PASS, exit 0** (racket 8.10) |

No number above is synthetic. Every figure comes from a real run;
the logs are in `receipts/`.

## Tooling (observed, not assumed)

- `coqc` / `coqchk` **8.18.0** (`/usr/bin/coqc`, compiled with OCaml 4.14.1)
- `ocamlc` / `ocamlopt` **4.14.1** (`/usr/bin/ocamlc`)
- `g++` **13.3.0**
- `guile` **3.0.9** (`/usr/bin/guile`)
- `racket` **8.10** (`/usr/bin/racket`). An earlier note claimed
  racket was absent; that was stale — the broken symlink
  `~/workspace/.tools/racket/bin/racket` was never the system binary.
  `racket scheme/reference.scm` exits 0, 8/8 cases PASS, after fixing
  three genuine source defects (one excess `)` each in the ALOAD and
  ASTORE clauses of `pmachine.scm`, binary `-` rejected by the
  `valid-expr?` validator) and one test defect (precedence case used
  `/` where the subset spells `div`). PH11B-SCM-001 is ADMIT.

An earlier recon note claimed coqc/ocamlc were missing; that was
wrong and is corrected in the charter §8. Direct execution proved
them present.

## Tree

```
phase-11b/
├── Makefile, verify.sh, _CoqProject, SHA256SUMS
├── ml/            ast, types, effects, int64_checked, ir, lowering,
│                  normalize, obligations, certificate, cloq_bridge (.ml)
├── scheme/        grammar, environment, lambda, hygiene, arithmetic,
│                  pmachine, evaluator, reference (.scm, #lang racket)
├── coq/           MachineState, Int64Semantics, TypedIR,
│                  SchemeSemantics, OperationalSemantics,
│                  CompilerCorrectness, TranslationValidation,
│                  FinanceRefinement, CloqBridge, Admission, Extraction (.v)
├── generated/vo/        fresh .vo objects from the 2026-12-02 build
├── generated/extracted/ phase11b.ml + phase11b.mli (real Coq extraction)
├── tests/         ml_driver.ml, differential.cpp, differential.sh,
│                  fixtures/ (16 ML + 4 hand-written .pm + .expected)
├── receipts/      coqchk, Print Assumptions, fresh-build log,
│                  differential log, hermetic selftest, scheme NOT_RUN
└── ledger/        proof-debt.jsonl (PH11B obligations)
```

## Build and verify

```
make          # coq + ml + cpp
make coq      # fresh compile of all 11 theories, .vo to generated/vo/,
              # then coqchk the 5 admitted closures (zero axioms is the gate)
make ml       # compile the 10 ML modules, link tests/ml_driver
make cpp      # build tests/differential against src/pmachine.hpp
make diff     # tests/differential.sh — 20 fixtures, real runs
./verify.sh   # verifies the delivered tree, fails closed
```

`verify.sh` exit codes: **0** = every leg ran and passed;
**2** = runnable legs pass, a known NOT_RUN leg remains (a toolchain
a leg needs is absent on the host); **1** = a runnable leg failed or
a deliverable is missing. It checks the manifest, coqchks the
delivered `.vo`, re-runs the differential harness (including the
Scheme leg when racket is present) and the repo selftest, and reports
any leg that cannot run as NOT_RUN with the exact reason.

## The P-machine target (as read)

`hermetic::Machine` (`../src/pmachine.hpp`): 29 ops — LIT LOD STO
ADD SUB MUL DIV MOD NEG EQ NE LT LE GT GE JMP JZ CALL RET HALT PRINT
DUP DROP SWAP ALOAD ASTORE ALEN. Memory 4096 cells, value stack max
1024, call stack max 256, default step limit 100000. Deterministic.
Failures: None, StackUnderflow, StackOverflow, DivByZero, BadAddress,
BadJump, CallUnderflow, StepLimit, NotHalted, ArithOverflow. Checked
int64 via `__int128`; DIV/MOD are C++ truncating (sign of dividend);
INT64_MIN / −1 and INT64_MIN % −1 fail closed with ArithOverflow.
Arrays: `mem[base]` = length, elements follow; ALOAD/ASTORE/ALEN are
bounds-checked including the FRACTURE fix against forged length
cells. The Coq model mirrors the C++ step semantics exactly,
including pc pre-advance and step counting before execution.

## The admitted subset (identical across ML, Scheme, Coq)

int64 literals (checked at lex time), variables (lexical scope),
unary minus, `+ - * / % == != < <= > >=`, array literals, indexing,
`len(a)`, `sum(a)`, `let` / assignment / `print` / `return`,
non-recursive functions with the v2 calling convention (caller pushes
args in order; callee prologue pops into param slots in reverse;
no recursion — statically allocated slots). Everything else is
rejected explicitly, never silently faked.

## ML compiler (OCaml, stdlib only, zero dependencies)

`ml/ast.ml` (AST + P-machine instruction type + lexer/parser),
`types.ml` (TInt/TBool/TArr/TFn; functions checked in topological
order over the call graph — forward refs accepted, cycles rejected),
`effects.ml` (effect classification + exact per-pc stack-depth
analysis), `int64_checked.ml` (checked ops with exact P-machine
failure semantics), `ir.ml` (typed IR + slot allocation + IR checks),
`lowering.ml` (deterministic lowering to the 29 P-machine ops),
`normalize.ml` (constant folding over closed literals only),
`obligations.ml` (PH11B obligation generation), `certificate.ml`
(abstract `Checked.t` — only `Checked.admit` constructs it, running
every gate; verification is recompile-and-compare, i.e. translation
validation), `cloq_bridge.ml` (KSB+ big-endian FP64 words, exact
integer residual verification; dyadic rationals are the exact FP64
interface).

ML type checking is not a substitute for Coq proofs. The compiler's
correctness claim is carried by the Coq theories and the
differential harness, not by the type checker.

Two real bugs were found by the differential harness and fixed in
this milestone (harness went 16/18 → 20/20):

1. `len(a)` / `sum(a)` were parsed as ordinary `Call`s, so the
   typechecker rejected them as unknown functions — even though
   `Ast.Len` / `Ast.Sum` nodes and their typing, IR, lowering and
   effect rules already existed. The parser now maps `len`/`sum`
   with exactly one argument to `Len`/`Sum` (arity errors otherwise).
   (`ml/ast.ml`)
2. `Ir.check_ir` resolved CALL arity by looking up the CALL
   instruction's own pc in the function-address table instead of the
   CALL's target, so every call was rejected as "targets a
   non-function". Arity is now resolved by target address.
   (`ml/ir.ml`)

## Scheme engine (Racket — runs: 8/8 PASS)

`grammar.scm` (S-expression grammar; external S-expressions are
data, never evaluated), `environment.scm` (lexical frames of boxed
cells), `lambda.scm` (closures), `hygiene.scm` (capture-avoiding
substitution, deterministic counter-based fresh names),
`arithmetic.scm` (exact integer/rational with int64 bounds),
`pmachine.scm` (P-machine in Scheme mirroring `pmachine.hpp`:
same instructions, same failure classes, same limits, fuel-bounded,
including the FRACTURE fix), `evaluator.scm` (reference evaluator,
explicit left-to-right call-by-value order, failures as values),
`reference.scm` (entry point: evaluates a program with the reference
evaluator and with the Scheme P-machine after Scheme-side lowering,
and compares canonical results; selftest with 8 cases).

## Coq reconstruction (Z-based, 11 files, all compile)

- `MachineState.v` — state record (pc/stack/calls/mem as a total
  function/out/steps/fail), checked ops as `option Z`.
- `Int64Semantics.v` — Some/None/completeness lemmas for
  add/sub/mul/neg/div/mod. DIV/MOD use **Z.quot/Z.rem**
  (truncating); Z.div/Z.modulo are Euclidean and must never be used.
- `TypedIR.v` — AST, tenv, typechecker. `TFn` carries an **arity
  nat**, not `list ty`: `Scheme Equality for ty` rejects a
  non-parametric `list ty` argument. Every parameter in the admitted
  subset is TInt, so arity carries the same information (ML records
  the full list, always all-TInt). Functions are checked in
  **definition order** here (stricter than ML's topological order —
  a sound subset; PH11B-COQ-003).
- `SchemeSemantics.v` — fuel-bounded big-step evaluation mirroring
  the Scheme evaluator. `ECall` is **not** covered by `eval_expr`
  (PH11B-COQ-004); full-relation determinism is not attempted
  (PH11B-COQ-005).
- `OperationalSemantics.v` — step function over all 29 ops,
  fuel-bounded run, `run_add` (fuel splitting), outcome_of.
- `CompilerCorrectness.v` — **`compile_correct` PROVED and
  kernel-checked**: for the arithmetic-expression subset, running
  the compiled code pushes exactly the evaluated value, with
  pc/mem/out/calls/steps accounted. Plus `compile_correct_0`,
  `eval_aexpr_det`, `eval_aexpr_sound`.
- `TranslationValidation.v` — `validate` = recompile-and-compare;
  `validate_sound`, `validate_complete`, `validate_run` (transfers
  `compile_correct_0` to any validated candidate).
- `FinanceRefinement.v` — double-entry conservation, settlement
  consistency, `round_div_error`, exact-integer present value,
  variance ≥ 0, exposure bound. FP64→ledger conversion itself is
  PH11B-FIN-001 (open).
- `CloqBridge.v` — **rewritten Z-based** (the nat version
  OOM-killed coqc: a 2^32 nat literal is a unary term). crc32
  (poly 0xEDB88320) with `crc_known` proved by reflexivity; KSB+
  wrap/unwrap; fp64_decode to exact dyadics (finite only);
  `bridge_sound` proved. BE and container round-trips are
  PH11B-CLOQ-007/008 (open); multi-equation residual is
  PH11B-CLOQ-006 (open).
- `Admission.v` — evidence classes (only EKernel/ERun admit),
  obligation record, the `Admit` predicate, and three admitted
  obligations proved from the kernel theorems
  (compile_correct, validate_run, bridge_sound) plus
  `phase11b_admitted_sound`.
- `Extraction.v` — extracts compile, validate, crc32_of,
  fp64_decode, bridge_check, residual_num to
  `generated/extracted/phase11b.ml`. `run`/`step` are **not**
  extracted (state carries `st_mem: nat -> Z`, a function field —
  PH11B-EXT-001).

With `Open Scope Z_scope`, every nat expression needs `%nat`
annotations or elaboration silently types it as Z. That and the
other hard-won proof details are recorded in the file headers
where they bite.

## CLOQ integration

Preserved: KSB+ canonical binary (12-byte magic `KSB+`, 4-byte
big-endian payload length, 4-byte big-endian crc32, payload
≤ 16777216), big-endian FP64 words, original request/response
bytes, independent exact-integer residual verification, the
existing Coq contracts (`check_sound` in `cloq/coq/Cloq.v`).
Scheme decodes finite binary64 to exact dyadic rationals; ML
generates typed requests; Coq checks certificates. Forward-error
accuracy is never claimed from backward-error bounds alone.
Numerical certificates never override financial conservation.

## Differential harness

`tests/differential.sh` builds `tests/ml_driver` (OCaml) and
`tests/differential` (C++ against the real `pmachine.hpp`), then
runs every fixture and compares the observed OUTCOME/OUTPUT against
the hand-written `.expected` file. 20/20 PASS on 2026-12-02.

| Fixture | What it covers | Expected |
| --- | --- | --- |
| f01_arith | `6 * 7` | ok, 42 |
| f02_precedence | `2 + 3 * 4` | ok, 14 |
| f03_neg_div | `-7 / 2`, `-7 % 2` (truncating) | ok, -3 -1 |
| f04_div_zero | `1 / 0` | FAIL:DivByZero |
| f05_overflow | `INT64_MAX + 1` | FAIL:ArithOverflow |
| f06_min_div_neg1 | `INT64_MIN / -1` | FAIL:ArithOverflow |
| f07_arrays | `[10,4,3]` indexing + add | ok, 17 |
| f08_array_oob | `a[5]` on length 2 | FAIL:BadAddress |
| f09_len_sum | `len`, `sum` builtins | ok, 3 12 |
| f10_fn | `fn add(x,y)` call | ok, 42 |
| f11_undef | undefined variable | ADMIT_FAIL |
| f12_recursion | recursive fn | ADMIT_FAIL |
| f13_capture | fn reading outer `let` | ADMIT_FAIL |
| f14_float | `1.5` literal | ADMIT_FAIL |
| f15_len_arity | `len(a, a)` | ADMIT_FAIL |
| f16_empty_arr | `sum([])`, `len([])` | ok, 0 0 |
| c01_stack_overflow | 1025 pushes (hand-written .pm) | FAIL:StackOverflow |
| c02_bad_jump | `JMP 9999` | FAIL:BadJump |
| c03_ret_underflow | `RET` with empty call stack | FAIL:CallUnderflow |
| c04_step_limit | `JMP 0` loop | FAIL:StepLimit |

Cross-runtime agreement is runtime evidence, not proof of general
semantic equivalence. A divergence is a finding, recorded in the
ledger; it is never smoothed over.

## Proof-debt ledger (`ledger/proof-debt.jsonl`)

18 obligations. **ADMIT (17):** PH11B-COQ-001 (compile_correct),
PH11B-COQ-002 (validate_run), PH11B-CLOQ-001 (bridge_sound, crc_known),
PH11B-FIN-002 (finance lemmas), PH11B-ML-001 (compiler run leg, 37/37),
PH11B-ML-003 (len/sum + CALL arity fixes), PH11B-CPP-001 (C++
selftest baseline), PH11B-SCM-001 (Scheme selftest 8/8, racket 8.10),
PH11B-COQ-003 (topological-order checker + soundness/completeness +
witness; program-level def-order-to-topo equivalence is NOT proved —
see the ledger entry), PH11B-COQ-004 (Ev_Call + conditional
call_correct; the callee hypothesis is separate obligation
PH11B-COQ-006), PH11B-COQ-005 (full-relation determinism),
PH11B-ML-002 (source line numbers through AST/IR/lowering),
PH11B-CLOQ-006 (multi-equation residual), PH11B-CLOQ-007 (BE
round-trip), PH11B-CLOQ-008 (container round-trip), PH11B-FIN-001
(FP64→ledger conversion contract), PH11B-EXT-001 (run/step
extraction, 15/15 extracted checks). **ACTIVE (1):** PH11B-COQ-006
(callee behaviour for a compiled statement body — the statement
semantics; design note `ledger/coq006-design.md`). Each entry
carries its proposition, source path, dependencies, evidence class,
acceptance criteria, verdict, and evidence pointer. No obligation
is deleted, substituted, deferred, or closed by unrelated evidence
(ADR-000); the ledger holds no UNRESOLVED verdicts.

## Known limitations (recorded, not hidden)

- PH11B-COQ-006 is ACTIVE: the callee behaviour for a compiled
  statement body (the statement semantics) is not yet proved; the
  `call_correct` theorem states it as an explicit hypothesis
  (see `ledger/coq006-design.md` for the three-step plan).
- The extracted Coq machine counts steps on a unary nat (`tick`
  does `st_steps + 1`, O(k) per step), so the 100,000-step fixture
  costs O(steps²) — several minutes in OCaml bytecode. This is a
  property of the extracted representation, not a semantic defect;
  the Coq model is not changed for performance.
- Program-level def-order-to-topo acceptance equivalence is NOT
  proved (PH11B-COQ-003 boundary): the topological checker exists
  and is sound and complete for its own order, but no kernel
  theorem states that a program accepted in definition order is
  accepted in topological order.
- The existing `hermetic-crystallization/coq/` theories (38 theorems,
  nat-based stack) remain UNCHECKED; Phase 11.B does not import them.

## Receipts (`receipts/`)

- `coq-fresh-build-2026-12-02.log` — clean rebuild of all 11 theories
  + coqchk, with `.vo` hashes for `generated/vo/`
- `coqchk-2026-12-03.log` — 6/6 modules checked, Axioms: `<none>`
- `print-assumptions-2026-12-03.log` — 33/33 theorems closed
- `differential-2026-12-02.log` — harness run, PASS=37 FAIL=0 (21
  ML/C++/Scheme checks + 15 extracted-machine checks + l01_lines)
- `hermetic-selftest-2026-12-02.log` — C++ baseline, 173/0, 5/5
- `scheme-run-2026-12-02.log` — Scheme selftest, 8/8 PASS, exit 0
  (racket 8.10); supersedes the NOT_RUN receipt below
- `scheme-not-run-2026-12-02.log` — the stale NOT_RUN note, kept as
  the historical record of the collapsed blocker claim
- `verify-<date>.log` — written by `./verify.sh` on each run

## Delivery

No push without Ahmad's explicit approval of the exact contents.
After any authorized push, the remote commit is read back and
verified. `SHA256SUMS` (95 entries) covers the delivered tree: the
charter, all sources, the delivered `generated/vo/*.vo` objects and
the extraction output. Build artifacts (`ml/*.cmo`, `coq/*.vo`,
`tests/*.cmo`, `tests/work/`) are excluded, and `receipts/` is
excluded — receipt logs are regenerated by each verification run.

EVIDENCE OR SILENCE.
