(* Phase 11.B — Coq: translation validation (recompile and compare). *)
(* SPDX-License-Identifier: AGPL-3.0-only *)
(*
   The certificate checker's Coq side: a candidate instruction
   list is admitted only if it is exactly the list the compiler
   produces for the same arithmetic expression (recompile and
   compare). [validate] is decidable; [validate_sound] says a
   passing candidate IS the compiler's output; [validate_run]
   transfers the compiler-correctness theorem to any validated
   candidate. No candidate is trusted on the strength of a hash
   or a success string alone: the check is the recompile.
*)

From Coq Require Import ZArith List Bool Lia.
Require Import Phase11B.MachineState Phase11B.Int64Semantics Phase11B.TypedIR Phase11B.SchemeSemantics
               Phase11B.OperationalSemantics Phase11B.CompilerCorrectness.
Import ListNotations.
Open Scope Z_scope.

Scheme Equality for instr.

Definition validate (a : aexpr) (code : list instr) : bool :=
  if list_eq_dec instr_eq_dec (compile a) code then true else false.

Lemma validate_sound : forall a code,
  validate a code = true -> code = compile a.
Proof.
  intros a code H. unfold validate in H.
  destruct (list_eq_dec instr_eq_dec (compile a) code) as [E | E].
  - symmetry. exact E.
  - discriminate H.
Qed.

Lemma validate_complete : forall a code,
  code = compile a -> validate a code = true.
Proof.
  intros a code H. unfold validate.
  destruct (list_eq_dec instr_eq_dec (compile a) code) as [E | E].
  - reflexivity.
  - exfalso. apply E. symmetry. exact H.
Qed.

(* A validated candidate runs exactly as the compiler's output. *)

Theorem validate_run : forall mem a v code rest st,
  eval_aexpr mem a v ->
  mem = st_mem st ->
  validate a code = true ->
  st_fail st = None ->
  st_pc st = 0%nat ->
  (length (st_stack st) + asize a <= stack_max)%nat ->
  exists st',
    run (length code) (code ++ rest) st = st'
    /\ st_fail st' = None
    /\ st_pc st' = length code
    /\ st_stack st' = v :: st_stack st
    /\ st_mem st' = st_mem st
    /\ st_out st' = st_out st
    /\ st_calls st' = st_calls st
    /\ st_steps st' = (st_steps st + length code)%nat.
Proof.
  intros mem a v code rest st Heval Hmem Hval Hfail Hpc Hlen.
  apply validate_sound in Hval. subst code.
  exact (compile_correct_0 mem a v rest st Heval Hmem Hfail Hpc Hlen).
Qed.
