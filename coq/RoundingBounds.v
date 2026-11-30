(* RoundingBounds.v — exactness: Q addition, subtraction and *)
(* multiplication-by-then-division introduce zero rounding error. *)
(* There is no rounding in Q. A cents-rounding bound (floor to 1/100 *)
(* with error < 1/100) is open proof debt, not proved here. *)
(* SPDX-License-Identifier: AGPL-3.0-only *)
(* Copyright (C) 2026 AHMADALIPARR *)

From Coq Require Import QArith Qring.
From SovereignFinance Require Import LedgerConservation.
Open Scope Q_scope.

Theorem q_add_sub_cancel :
  forall a b : Q, (a + b - b == a)%Q.
Proof. intros. ring. Qed.

Theorem q_add_exact :
  forall a b : Q, ((a + b) - (a + b) == 0)%Q.
Proof. intros. ring. Qed.

Theorem q_mul_div_cancel :
  forall a b : Q, ~ (b == 0)%Q -> (a * b / b == a)%Q.
Proof. intros a b Hb. field. exact Hb. Qed.

Theorem q_transfer_zero_error :
  forall a b x : Q,
    ((fst (qtransfer a b x) + snd (qtransfer a b x)) - (a + b) == 0)%Q.
Proof.
  intros a b x.
  rewrite qtransfer_conservation. ring.
Qed.

Print Assumptions q_add_sub_cancel.
Print Assumptions q_mul_div_cancel.
Print Assumptions q_transfer_zero_error.
