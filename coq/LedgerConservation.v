(* LedgerConservation.v — transfer conservation and no-overdraft. *)
(* SPDX-License-Identifier: AGPL-3.0-only *)
(* Copyright (C) 2026 AHMADALIPARR *)
(*
  Z part: verbatim as given. Q part: the same transfer over exact
  rationals (QArith). Money is Q; the Z transfer is the minor-unit
  (integer cents) form of the same statement.
*)

From Coq Require Import ZArith Lia.
Open Scope Z_scope.

Definition transfer (a b x : Z) : Z * Z :=
  (a - x, b + x).

Theorem transfer_conservation :
  forall a b x : Z,
    fst (transfer a b x) +
    snd (transfer a b x) = a + b.
Proof.
  intros.
  unfold transfer.
  simpl.
  lia.
Qed.

Theorem transfer_no_overdraft :
  forall a b x : Z,
    0 <= x ->
    x <= a ->
    0 <= fst (transfer a b x).
Proof.
  intros.
  unfold transfer.
  simpl.
  lia.
Qed.

Print Assumptions transfer_conservation.
Print Assumptions transfer_no_overdraft.

From Coq Require Import QArith Qring.
Open Scope Q_scope.

Definition qtransfer (a b x : Q) : Q * Q := (a - x, b + x)%Q.

Theorem qtransfer_conservation :
  forall a b x : Q,
    (fst (qtransfer a b x) + snd (qtransfer a b x))%Q == (a + b)%Q.
Proof.
  intros. unfold qtransfer. simpl. ring.
Qed.

Theorem qtransfer_no_overdraft :
  forall a b x : Q,
    (0 <= x)%Q -> (x <= a)%Q -> (0 <= fst (qtransfer a b x))%Q.
Proof.
  intros a b x H0 H1. unfold qtransfer. simpl.
  assert (Hle : (x + - x <= a + - x)%Q).
  { apply Qplus_le_compat; [exact H1 | apply Qle_refl]. }
  rewrite Qplus_opp_r in Hle.
  exact Hle.
Qed.

Print Assumptions qtransfer_conservation.
Print Assumptions qtransfer_no_overdraft.
