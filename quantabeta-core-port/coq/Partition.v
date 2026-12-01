(* Port of crates/ramanujan-ops/src/partition.rs *)
(* SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
   Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust. *)

From Coq Require Import ZArith List Lia.
From QuantaBeta Require Import Features.
Import ListNotations.
Open Scope Z_scope.

(* p(5k+4) = 0 (mod 5) for k in 0..=max_k *)
Definition verify_ramanujan_congruence_5 (max_k : nat) : bool :=
  let p := partition_numbers (5 * max_k + 4) in
  forallb (fun k => Z.eqb (Z.rem (nth (5 * k + 4) p 0) 5) 0) (seq 0 (S max_k)).

(* p(7k+5) = 0 (mod 7) for k in 0..=max_k *)
Definition verify_ramanujan_congruence_7 (max_k : nat) : bool :=
  let p := partition_numbers (7 * max_k + 5) in
  forallb (fun k => Z.eqb (Z.rem (nth (7 * k + 5) p 0) 7) 0) (seq 0 (S max_k)).

(* exact state count p(n) *)
Definition complexity_invariant (n : nat) : Z := nth n (partition_numbers n) 0.

(* congruence checks are exactly the bounded statements *)
Lemma verify_5_spec : forall max_k, verify_ramanujan_congruence_5 max_k = true ->
  forall k, (k <= max_k)%nat -> Z.rem (nth (5 * k + 4) (partition_numbers (5 * max_k + 4)) 0) 5 = 0.
Proof.
  intros max_k H k Hk. unfold verify_ramanujan_congruence_5 in H.
  rewrite forallb_forall in H. apply Z.eqb_eq, H, in_seq. lia.
Qed.

Lemma verify_7_spec : forall max_k, verify_ramanujan_congruence_7 max_k = true ->
  forall k, (k <= max_k)%nat -> Z.rem (nth (7 * k + 5) (partition_numbers (7 * max_k + 5)) 0) 7 = 0.
Proof.
  intros max_k H k Hk. unfold verify_ramanujan_congruence_7 in H.
  rewrite forallb_forall in H. apply Z.eqb_eq, H, in_seq. lia.
Qed.
