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
