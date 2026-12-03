(* Phase 11.B — Coq: checked int64 semantics. *)
(* SPDX-License-Identifier: AGPL-3.0-only *)
(*
   Correspondence lemmas for the checked operations of
   MachineState.v: when a checked operation returns Some v, v is
   the exact mathematical result; when it returns None, the exact
   result leaves int64 range or the operation is undefined.
   These are the lemmas the compiler-correctness proof and the
   machine step function rely on. Division and remainder use
   Z.quot / Z.rem (truncating, matching C++ and the P-machine).
*)

From Coq Require Import ZArith List Bool Lia.
Require Import Phase11B.MachineState.
Import ListNotations.
Open Scope Z_scope.

(* --- addition --- *)

Lemma checked_add_some : forall a b v,
  checked_add a b = Some v -> v = a + b /\ in_int64 (a + b).
Proof.
  intros a b v H. unfold checked_add in H.
  destruct (in_int64_b (a + b)) eqn:E.
  - inversion H. subst. split; [reflexivity|].
    apply in_int64_b_correct. exact E.
  - discriminate H.
Qed.

Lemma checked_add_none : forall a b,
  checked_add a b = None -> ~ in_int64 (a + b).
Proof.
  intros a b H. unfold checked_add in H.
  destruct (in_int64_b (a + b)) eqn:E.
  - discriminate H.
  - apply in_int64_b_false. exact E.
Qed.

Lemma checked_add_complete : forall a b,
  in_int64 (a + b) -> checked_add a b = Some (a + b).
Proof.
  intros a b H. unfold checked_add.
  destruct (in_int64_b (a + b)) eqn:E; [reflexivity|].
  apply in_int64_b_false in E. contradiction.
Qed.

(* --- subtraction --- *)

Lemma checked_sub_some : forall a b v,
  checked_sub a b = Some v -> v = a - b /\ in_int64 (a - b).
Proof.
  intros a b v H. unfold checked_sub in H.
  destruct (in_int64_b (a - b)) eqn:E.
  - inversion H. subst. split; [reflexivity|].
    apply in_int64_b_correct. exact E.
  - discriminate H.
Qed.

Lemma checked_sub_none : forall a b,
  checked_sub a b = None -> ~ in_int64 (a - b).
Proof.
  intros a b H. unfold checked_sub in H.
  destruct (in_int64_b (a - b)) eqn:E.
  - discriminate H.
  - apply in_int64_b_false. exact E.
Qed.

Lemma checked_sub_complete : forall a b,
  in_int64 (a - b) -> checked_sub a b = Some (a - b).
Proof.
  intros a b H. unfold checked_sub.
  destruct (in_int64_b (a - b)) eqn:E; [reflexivity|].
  apply in_int64_b_false in E. contradiction.
Qed.

(* --- multiplication --- *)

Lemma checked_mul_some : forall a b v,
  checked_mul a b = Some v -> v = a * b /\ in_int64 (a * b).
Proof.
  intros a b v H. unfold checked_mul in H.
  destruct (in_int64_b (a * b)) eqn:E.
  - inversion H. subst. split; [reflexivity|].
    apply in_int64_b_correct. exact E.
  - discriminate H.
Qed.

Lemma checked_mul_none : forall a b,
  checked_mul a b = None -> ~ in_int64 (a * b).
Proof.
  intros a b H. unfold checked_mul in H.
  destruct (in_int64_b (a * b)) eqn:E.
  - discriminate H.
  - apply in_int64_b_false. exact E.
Qed.

Lemma checked_mul_complete : forall a b,
  in_int64 (a * b) -> checked_mul a b = Some (a * b).
Proof.
  intros a b H. unfold checked_mul.
  destruct (in_int64_b (a * b)) eqn:E; [reflexivity|].
  apply in_int64_b_false in E. contradiction.
Qed.

(* --- negation --- *)

Lemma checked_neg_some : forall a v,
  checked_neg a = Some v -> v = - a /\ in_int64 (- a).
Proof.
  intros a v H. unfold checked_neg in H.
  destruct (in_int64_b (- a)) eqn:E.
  - inversion H. subst. split; [reflexivity|].
    apply in_int64_b_correct. exact E.
  - discriminate H.
Qed.

Lemma checked_neg_none : forall a,
  checked_neg a = None -> ~ in_int64 (- a).
Proof.
  intros a H. unfold checked_neg in H.
  destruct (in_int64_b (- a)) eqn:E.
  - discriminate H.
  - apply in_int64_b_false. exact E.
Qed.

(* --- division (truncating) --- *)

Lemma checked_div_some : forall a b v,
  checked_div a b = Some v ->
  v = Z.quot a b /\ b <> 0 /\ ~ (a = int64_min /\ b = -1).
Proof.
  intros a b v H. unfold checked_div in H.
  destruct (b =? 0)%Z eqn:E0.
  - discriminate H.
  - destruct ((a =? int64_min) && (b =? -1))%Z eqn:E1.
    + discriminate H.
    + inversion H. subst. split; [reflexivity|]. split.
      * apply Z.eqb_neq. exact E0.
      * rewrite andb_false_iff in E1.
        destruct E1 as [E1 | E1].
        -- intros [Ha Hb].
           assert ((a =? int64_min)%Z = true) as Ht by (apply Z.eqb_eq; exact Ha).
           congruence.
        -- intros [Ha Hb].
           assert ((b =? -1)%Z = true) as Ht by (apply Z.eqb_eq; exact Hb).
           congruence.
Qed.

Lemma checked_div_none : forall a b,
  checked_div a b = None -> b = 0 \/ (a = int64_min /\ b = -1).
Proof.
  intros a b H. unfold checked_div in H.
  destruct (b =? 0)%Z eqn:E0.
  - left. apply Z.eqb_eq. exact E0.
  - destruct ((a =? int64_min) && (b =? -1))%Z eqn:E1.
    + right. rewrite andb_true_iff in E1.
      destruct E1 as [E1 E2].
      apply Z.eqb_eq in E1. apply Z.eqb_eq in E2.
      split; assumption.
    + discriminate H.
Qed.

Lemma checked_div_complete : forall a b,
  b <> 0 -> ~ (a = int64_min /\ b = -1) ->
  checked_div a b = Some (Z.quot a b).
Proof.
  intros a b Hb Hmin. unfold checked_div.
  destruct (b =? 0)%Z eqn:E0.
  - apply Z.eqb_eq in E0. contradiction.
  - destruct ((a =? int64_min) && (b =? -1))%Z eqn:E1.
    + rewrite andb_true_iff in E1. destruct E1 as [E1 E2].
      apply Z.eqb_eq in E1. apply Z.eqb_eq in E2.
      exfalso. apply Hmin. split; assumption.
    + reflexivity.
Qed.

(* --- remainder (truncating) --- *)

Lemma checked_mod_some : forall a b v,
  checked_mod a b = Some v ->
  v = Z.rem a b /\ b <> 0 /\ ~ (a = int64_min /\ b = -1).
Proof.
  intros a b v H. unfold checked_mod in H.
  destruct (b =? 0)%Z eqn:E0.
  - discriminate H.
  - destruct ((a =? int64_min) && (b =? -1))%Z eqn:E1.
    + discriminate H.
    + inversion H. subst. split; [reflexivity|]. split.
      * apply Z.eqb_neq. exact E0.
      * rewrite andb_false_iff in E1.
        destruct E1 as [E1 | E1].
        -- intros [Ha Hb].
           assert ((a =? int64_min)%Z = true) as Ht by (apply Z.eqb_eq; exact Ha).
           congruence.
        -- intros [Ha Hb].
           assert ((b =? -1)%Z = true) as Ht by (apply Z.eqb_eq; exact Hb).
           congruence.
Qed.

Lemma checked_mod_none : forall a b,
  checked_mod a b = None -> b = 0 \/ (a = int64_min /\ b = -1).
Proof.
  intros a b H. unfold checked_mod in H.
  destruct (b =? 0)%Z eqn:E0.
  - left. apply Z.eqb_eq. exact E0.
  - destruct ((a =? int64_min) && (b =? -1))%Z eqn:E1.
    + right. rewrite andb_true_iff in E1.
      destruct E1 as [E1 E2].
      apply Z.eqb_eq in E1. apply Z.eqb_eq in E2.
      split; assumption.
    + discriminate H.
Qed.

Lemma checked_mod_complete : forall a b,
  b <> 0 -> ~ (a = int64_min /\ b = -1) ->
  checked_mod a b = Some (Z.rem a b).
Proof.
  intros a b Hb Hmin. unfold checked_mod.
  destruct (b =? 0)%Z eqn:E0.
  - apply Z.eqb_eq in E0. contradiction.
  - destruct ((a =? int64_min) && (b =? -1))%Z eqn:E1.
    + rewrite andb_true_iff in E1. destruct E1 as [E1 E2].
      apply Z.eqb_eq in E1. apply Z.eqb_eq in E2.
      exfalso. apply Hmin. split; assumption.
    + reflexivity.
Qed.
