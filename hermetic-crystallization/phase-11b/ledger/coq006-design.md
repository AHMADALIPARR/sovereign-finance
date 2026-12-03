# PH11B-COQ-006 design note (written 2026-12-02 ~23:30 PST, not yet implemented)

## Obligation (per CompilerCorrectness.v header, authoritative)

Discharge the callee hypothesis of `call_correct` for a compiled
statement body. The header already names this PH11B-COQ-006 ("the
statement semantics"). There is no separate COQ-007: COQ-007 was
registered in error on 2026-12-02 ~23:27 PST and is merged into
COQ-006 here. Do not re-register it.

## What call_correct assumes

From the entry state (pc = callee target, arguments on the stack in
order with the last argument on top, return address pushed on the
call stack), running `fuel_callee` steps ends at the return pc with
the return value `r` on the stack and the call stack restored. The
callee code itself is arbitrary in `call_correct`; COQ-006 must
supply the behaviour for code the ML lowering actually emits.

## The gap

`CompilerCorrectness.v` only compiles `aexpr` (AInt/ANeg/ABin —
closed arithmetic, NO variables) and proves `compile_correct` for
that subset. There is no statement compiler in Coq. A real function
body references its parameters, so the first step is variables.

## Steps (in order)

1. **Variables in aexpr.** Add `AVar : nat -> aexpr` (variable =
   memory slot). `compile (AVar s) = [LOD (Z.of_nat s)]`. Extend
   `eval_aexpr` with a variable case that reads the value from the
   state's memory at that slot. Extend `compile_correct` with the
   variable case: the statement needs an environment-as-memory
   correspondence (the slots the expression reads hold the values
   the environment assigns). The prologue STOs establish exactly
   that correspondence for parameters.
2. **Single-return bodies.** A function `f(params) = [SReturn e]`
   where `e` is an aexpr-with-variables compiles to: prologue STOs
   (pop arguments into parameter slots, last parameter first, as
   `lowering.ml` `gen_function` emits) ++ `compile e` ++ `[RET]`.
   Prove the callee behaviour for this class from the entry state,
   using the extended `compile_correct` (step 1) plus the existing
   `step_call` / `step_ret` / `ret_returns` lemmas. This discharges
   the callee hypothesis for every single-return function — the
   class the current Coq compiler can already express once step 1
   lands.
3. **Full statement bodies.** Define a statement compiler
   (`compile_stmt` / `compile_stmts`: let/assign/print/return, with
   the slot allocation of `ir.ml`) and prove its correctness against
   both the operational semantics and the Scheme big-step semantics
   (`eval_stmts`). This is the full COQ-006. It is the largest step
   and is NOT attempted until steps 1–2 are kernel-checked.

## What NOT to do

- Do not change `tick` (`st_steps + 1`) for performance: the
  `CompilerCorrectness.v` proofs state `(st_steps st + 1)%nat` in
  ~15 sites; changing the definition breaks those proofs. The
  extracted machine's O(steps^2) cost on the 100k-step fixture is
  a property of the extracted unary-nat representation, recorded
  honestly, not a semantic defect.
- Do not claim COQ-006 discharged from the single-return class
  alone: steps 1–2 discharge the hypothesis for that class only;
  the obligation stays ACTIVE until step 3 (or an explicitly
  restated proposition) is kernel-checked.
- Do not narrow COQ-006's proposition after the fact (ADR-000
  forbids obligation-substitution). If the class covered changes,
  record the class covered in the evidence, not by rewriting the
  proposition.
