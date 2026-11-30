(* NetPresentValue.v — net present value over exact Q (SF-011). *)
(* NPV is the finite sum of discounted cash flows: a flow (t, cf)
   contributes cf / (1 + r)^t. The development proves the basic
   properties: the empty sum is zero, NPV adds over concatenated flow
   lists, NPV scales linearly, and the discount factor inverts
   compounding. *)
(* SPDX-License-Identifier: AGPL-3.0-only *)
(* Copyright (C) 2026 AHMADALIPARR *)

From Coq Require Import QArith Qring Qpower List.
Import ListNotations.
From SovereignFinance Require Import DoubleEntry CompoundInterest.
Open Scope Q_scope.

Definition npv_discount (r : Q) (t : nat) : Q := / qpow (1 + r) t.

(* NPV as a finite sum of discounted cash flows. *)
Fixpoint npv (r : Q) (cfs : list (nat * Q)) : Q :=
  match cfs with
  | [] => 0
  | (t, cf) :: cfs' => cf * npv_discount r t + npv r cfs'
  end.

Lemma npv_discount_inv :
  forall r t, ~ ((1 + r) == 0)%Q ->
    (npv_discount r t * qpow (1 + r) t == 1)%Q.
Proof.
  intros r t Hr. unfold npv_discount.
  rewrite Qmult_comm. apply Qmult_inv_r.
  apply qpow_neq_0. exact Hr.
Qed.

Theorem npv_nil : forall r, (npv r [] == 0)%Q.
Proof. intros r. reflexivity. Qed.

Theorem npv_cons :
  forall r t cf cfs,
    (npv r ((t, cf) :: cfs)
     == cf * npv_discount r t + npv r cfs)%Q.
Proof. intros r t cf cfs. simpl. ring. Qed.

(* Additivity over cash flows: concatenating two flow lists adds
   their NPVs. *)
Theorem npv_app :
  forall r cfs1 cfs2,
    (npv r (cfs1 ++ cfs2) == npv r cfs1 + npv r cfs2)%Q.
Proof.
  intros r cfs1 cfs2. revert cfs2.
  induction cfs1 as [|(t, cf) cfs1 IH]; intros cfs2.
  - simpl. ring.
  - simpl. rewrite IH. ring.
Qed.

(* Linearity: scaling every cash flow by k scales the NPV by k. *)
Theorem npv_scale :
  forall r k cfs,
    (npv r (map (fun p => (fst p, k * snd p)) cfs)
     == k * npv r cfs)%Q.
Proof.
  intros r k cfs.
  induction cfs as [|(t, cf) cfs IH]; simpl.
  - ring.
  - rewrite IH. ring.
Qed.

(* NPV as a qsum of discounted flows (connection to DoubleEntry). *)
Theorem npv_qsum :
  forall r cfs,
    (npv r cfs
     == qsum (map (fun p => snd p * npv_discount r (fst p)) cfs))%Q.
Proof.
  intros r cfs.
  induction cfs as [|(t, cf) cfs IH]; simpl.
  - ring.
  - rewrite IH. ring.
Qed.

Theorem npv_single :
  forall r t cf, (npv r [(t, cf)] == cf * npv_discount r t)%Q.
Proof. intros r t cf. simpl. ring. Qed.

Theorem npv_time_zero :
  forall r cf, (npv r [(0%nat, cf)] == cf)%Q.
Proof.
  intros r cf. simpl. unfold npv_discount. simpl.
  assert (Hi : (/ 1 == 1)%Q) by reflexivity.
  rewrite Hi. ring.
Qed.

(* Concrete example: r = 1, one flow of 2 at t = 1: NPV = 2 / 2 = 1. *)
Example npv_example :
  (npv 1 [(1%nat, 2)] == 1)%Q.
Proof. vm_compute. reflexivity. Qed.

(* NEGATIVE regression test: NPV is NOT the undiscounted sum.
   The flow of 2 at t = 1 with r = 1 is worth 1, not 2. *)
Theorem npv_not_undiscounted :
  ~ (npv 1 [(1%nat, 2)] == 2)%Q.
Proof.
  intro H. vm_compute in H. unfold Qeq in H. simpl in H. discriminate.
Qed.

Print Assumptions npv_discount_inv.
Print Assumptions npv_app.
Print Assumptions npv_scale.
Print Assumptions npv_qsum.
Print Assumptions npv_time_zero.
Print Assumptions npv_not_undiscounted.

(* Print Assumptions for the remaining theorems/lemmas. *)
Print Assumptions npv_cons.
Print Assumptions npv_example.
Print Assumptions npv_nil.
Print Assumptions npv_single.
