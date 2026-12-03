(* Phase 11.B — Coq: admission gate. *)
(* SPDX-License-Identifier: AGPL-3.0-only *)
(*
   The Hermetic admission gate in Coq. An obligation is a
   proposition plus its evidence class. [Admit] holds only when
   the proposition is proved (a Coq proof is supplied) AND the
   evidence class is one the gate accepts (kernel-checked or an
   actual executed run). Source inspection and manual review are
   recorded as evidence but do NOT admit on their own: they are
   not machine checks. The gate is a predicate, not a boolean
   that could be set to true by fiat: to claim [Admit o] you
   must supply a proof of [obl_prop o].
   The concrete admitted obligations below are the kernel-checked
   theorems of this phase (compiler correctness, translation
   validation, CLOQ bridge soundness). Anything not listed here
   with a proof is UNRESOLVED, not admitted.
*)

From Coq Require Import ZArith List Bool Lia.
Require Import Phase11B.MachineState Phase11B.Int64Semantics Phase11B.TypedIR
               Phase11B.SchemeSemantics Phase11B.OperationalSemantics
               Phase11B.CompilerCorrectness Phase11B.TranslationValidation
               Phase11B.FinanceRefinement Phase11B.CloqBridge.
Import ListNotations.
Open Scope Z_scope.

Inductive evidence_class : Type :=
  | EKernel (* kernel-checked Coq proof, zero axioms *)
  | ERun    (* an actual executed run with a receipt *)
  | ESource (* source inspection, no execution *)
  | EManual (* manual review, no machine check *).

Record obligation : Type := mkObligation {
  obl_id : nat;
  obl_prop : Prop;
  obl_evidence : evidence_class
}.

Definition evidence_admits (e : evidence_class) : bool :=
  match e with
  | EKernel => true
  | ERun => true
  | ESource => false
  | EManual => false
  end.

Definition Admit (o : obligation) : Prop :=
  obl_prop o /\ evidence_admits (obl_evidence o) = true.

Lemma admit_prop : forall o, Admit o -> obl_prop o.
Proof. intros o [H _]. exact H. Qed.

Lemma admit_evidence : forall o, Admit o -> evidence_admits (obl_evidence o) = true.
Proof. intros o [_ H]. exact H. Qed.

Definition all_admitted (obs : list obligation) : Prop :=
  forall o, In o obs -> Admit o.

Lemma all_admitted_cons : forall o obs,
  Admit o -> all_admitted obs -> all_admitted (o :: obs).
Proof.
  intros o obs Ho H x Hx. destruct Hx as [-> | Hx].
  - exact Ho.
  - apply H. exact Hx.
Qed.

Lemma all_admitted_app : forall obs1 obs2,
  all_admitted obs1 -> all_admitted obs2 -> all_admitted (obs1 ++ obs2).
Proof.
  intros obs1 obs2 H1 H2 o Ho.
  apply in_app_or in Ho. destruct Ho as [Ho | Ho].
  - apply H1. exact Ho.
  - apply H2. exact Ho.
Qed.

(* --- the admitted obligations of this phase --- *)
(* Each proposition is the statement of a kernel-checked theorem
   in this directory. The admission is proved by that theorem. *)

Definition obl_compile_correct : obligation :=
  mkObligation 100
    (forall mem a v, eval_aexpr mem a v -> forall pre rest st,
       mem = st_mem st ->
       st_fail st = None ->
       st_pc st = length pre ->
       (length (st_stack st) + asize a <= stack_max)%nat ->
       exists st',
         run (length (compile a)) (pre ++ compile a ++ rest) st = st'
         /\ st_fail st' = None
         /\ st_pc st' = (length pre + length (compile a))%nat
         /\ st_stack st' = v :: st_stack st
         /\ st_mem st' = st_mem st
         /\ st_out st' = st_out st
         /\ st_calls st' = st_calls st
         /\ st_steps st' = (st_steps st + length (compile a))%nat)
    EKernel.

Lemma obl_compile_correct_admitted : Admit obl_compile_correct.
Proof.
  unfold Admit, obl_compile_correct. split.
  - exact compile_correct.
  - reflexivity.
Qed.

Definition obl_validate_run : obligation :=
  mkObligation 101
    (forall mem a v code rest st,
       eval_aexpr mem a v -> mem = st_mem st -> validate a code = true ->
       st_fail st = None -> st_pc st = 0%nat ->
       (length (st_stack st) + asize a <= stack_max)%nat ->
       exists st',
         run (length code) (code ++ rest) st = st'
         /\ st_fail st' = None
         /\ st_pc st' = length code
         /\ st_stack st' = v :: st_stack st
         /\ st_mem st' = st_mem st
         /\ st_out st' = st_out st
         /\ st_calls st' = st_calls st
         /\ st_steps st' = (st_steps st + length code)%nat)
    EKernel.

Lemma obl_validate_run_admitted : Admit obl_validate_run.
Proof.
  unfold Admit, obl_validate_run. split.
  - exact validate_run.
  - reflexivity.
Qed.

Definition obl_bridge_sound : obligation :=
  mkObligation 102
    (forall req res, bridge_check req res = true -> certified req res)
    EKernel.

Lemma obl_bridge_sound_admitted : Admit obl_bridge_sound.
Proof.
  unfold Admit, obl_bridge_sound. split.
  - exact bridge_sound.
  - reflexivity.
Qed.

Definition phase11b_admitted : list obligation :=
  [obl_compile_correct; obl_validate_run; obl_bridge_sound].

Lemma phase11b_admitted_sound : all_admitted phase11b_admitted.
Proof.
  unfold all_admitted, phase11b_admitted. intros o Ho.
  destruct Ho as [<- | [<- | [<- | Ho]]].
  - exact obl_compile_correct_admitted.
  - exact obl_validate_run_admitted.
  - exact obl_bridge_sound_admitted.
  - contradiction.
Qed.
