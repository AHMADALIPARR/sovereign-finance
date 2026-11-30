(* NoArbitrage.v — FX round-trip and put-call parity identities over Q. *)
(* These are identities, not market claims: if the FX product is 1, a *)
(* round trip returns the starting amount; if C is defined by parity, *)
(* C - P equals the discounted forward. *)
(* SPDX-License-Identifier: AGPL-3.0-only *)
(* Copyright (C) 2026 AHMADALIPARR *)

From Coq Require Import QArith Qring.
Open Scope Q_scope.

Theorem fx_roundtrip :
  forall a r12 r23 r31 : Q,
    (r12 * r23 * r31 == 1)%Q ->
    (a * r12 * r23 * r31 == a)%Q.
Proof.
  intros a r12 r23 r31 H.
  assert (Hassoc : (a * r12 * r23 * r31 == a * (r12 * r23 * r31))%Q) by ring.
  rewrite Hassoc. rewrite H. ring.
Qed.

Theorem fx_no_profit :
  forall a r12 r23 r31 : Q,
    (r12 * r23 * r31 == 1)%Q ->
    ~ (a < a * r12 * r23 * r31)%Q.
Proof.
  intros a r12 r23 r31 H Hlt.
  rewrite fx_roundtrip in Hlt by exact H.
  exact (Qlt_irrefl a Hlt).
Qed.

Theorem put_call_parity :
  forall C P S K d : Q,
    (C == S - K * d + P)%Q ->
    (C - P == S - K * d)%Q.
Proof.
  intros C P S K d H. rewrite H. ring.
Qed.

Print Assumptions fx_roundtrip.
Print Assumptions fx_no_profit.
Print Assumptions put_call_parity.
