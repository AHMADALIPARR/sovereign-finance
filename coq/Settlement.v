(* Settlement.v — a batch of settlement steps conserves the total. *)
(* One step moves x from the first account to the second (transfer). *)
(* SPDX-License-Identifier: AGPL-3.0-only *)
(* Copyright (C) 2026 AHMADALIPARR *)

From Coq Require Import ZArith Lia List.
Import ListNotations.
From SovereignFinance Require Import LedgerConservation.
Open Scope Z_scope.

Definition settle_step (s : Z * Z) (x : Z) : Z * Z :=
  transfer (fst s) (snd s) x.

Definition settle_batch (s : Z * Z) (xs : list Z) : Z * Z :=
  fold_left settle_step xs s.

Theorem settle_batch_conservation :
  forall xs s,
    fst (settle_batch s xs) + snd (settle_batch s xs)
    = fst s + snd s.
Proof.
  intros xs s. revert s.
  induction xs as [|x xs IH]; intros s; simpl.
  - lia.
  - transitivity (fst (settle_step s x) + snd (settle_step s x)).
    + apply IH.
    + unfold settle_step. apply transfer_conservation.
Qed.

Print Assumptions settle_batch_conservation.

(* Q batch settlement (SF-004). The same batch argument as the Z
   version above, over exact rationals: one step is qtransfer, and
   each step conserves the pair total, so the whole batch does. *)
(* SPDX-License-Identifier: AGPL-3.0-only *)
(* Copyright (C) 2026 AHMADALIPARR *)

From Coq Require Import QArith Qring.
Open Scope Q_scope.

Definition qsettle_step (s : Q * Q) (x : Q) : Q * Q :=
  qtransfer (fst s) (snd s) x.

Definition qsettle_batch (s : Q * Q) (xs : list Q) : Q * Q :=
  fold_left qsettle_step xs s.

Lemma qsettle_batch_nil :
  forall s, qsettle_batch s [] = s.
Proof. intros s. reflexivity. Qed.

Lemma qsettle_batch_cons :
  forall s x xs,
    qsettle_batch s (x :: xs) = qsettle_batch (qsettle_step s x) xs.
Proof. intros s x xs. reflexivity. Qed.

Theorem qsettle_batch_conservation :
  forall xs s,
    (fst (qsettle_batch s xs) + snd (qsettle_batch s xs)
     == fst s + snd s)%Q.
Proof.
  intros xs s. revert s.
  induction xs as [|x xs IH]; intros s.
  - rewrite qsettle_batch_nil. ring.
  - rewrite qsettle_batch_cons.
    apply Qeq_trans with
      (fst (qsettle_step s x) + snd (qsettle_step s x))%Q.
    + apply IH.
    + unfold qsettle_step. apply qtransfer_conservation.
Qed.

(* Concrete example: (3, 5), settle [1; 2] -> (0, 8); total stays 8. *)
Example qsettle_batch_example :
  (fst (qsettle_batch (3, 5) [1; 2]) == 0)%Q
  /\ (snd (qsettle_batch (3, 5) [1; 2]) == 8)%Q.
Proof. split; vm_compute; reflexivity. Qed.

(* NEGATIVE regression test: the total is conserved, not zeroed.
   A batch starting from (5, 0) does NOT sum to zero; claiming it
   does is false. *)
Theorem qsettle_batch_not_always_zero :
  ~ (forall xs : list Q,
      (fst (qsettle_batch (5, 0) xs) + snd (qsettle_batch (5, 0) xs)
       == 0)%Q).
Proof.
  intros H. specialize (H []).
  rewrite qsettle_batch_nil in H.
  vm_compute in H. unfold Qeq in H. simpl in H. discriminate.
Qed.

Print Assumptions qsettle_batch_conservation.
Print Assumptions qsettle_batch_not_always_zero.

(* Print Assumptions for the remaining theorems/lemmas. *)
Print Assumptions qsettle_batch_cons.
Print Assumptions qsettle_batch_example.
Print Assumptions qsettle_batch_nil.
