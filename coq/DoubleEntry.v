(* DoubleEntry.v — a balanced transaction sums to zero; a ledger of *)
(* balanced transactions sums to zero. Amounts are exact Q. *)
(* SPDX-License-Identifier: AGPL-3.0-only *)
(* Copyright (C) 2026 AHMADALIPARR *)

From Coq Require Import QArith Qring List.
Import ListNotations.
From SovereignFinance Require Import LedgerConservation.
Open Scope Q_scope.

Definition qsum (xs : list Q) : Q := fold_right Qplus 0%Q xs.

Definition balanced (tx : list Q) : Prop := (qsum tx == 0)%Q.

Theorem qsum_app :
  forall xs ys : list Q,
    (qsum (xs ++ ys) == qsum xs + qsum ys)%Q.
Proof.
  induction xs as [|x xs IH]; intros ys; simpl.
  - ring.
  - rewrite IH. ring.
Qed.

Theorem balanced_transfer :
  forall x : Q, balanced [x; (- x)%Q].
Proof.
  intros x. unfold balanced, qsum. simpl. ring.
Qed.

Theorem ledger_conservation :
  forall txs : list (list Q),
    (forall tx, In tx txs -> balanced tx) ->
    (qsum (concat txs) == 0)%Q.
Proof.
  induction txs as [|tx txs IH]; intros H; simpl.
  - ring.
  - rewrite qsum_app.
    assert (Hb : balanced tx) by (apply H; left; reflexivity).
    unfold balanced in Hb.
    rewrite Hb.
    rewrite IH.
    + ring.
    + intros t Hin. apply H. right. exact Hin.
Qed.

Print Assumptions ledger_conservation.
Print Assumptions balanced_transfer.
Print Assumptions qsum_app.
