(* Hermetic Crystallization — arithmetic correctness.
   Status: UNCHECKED (coqc unavailable on this machine).
   No Admitted. No axioms. Natural-number arithmetic proved by
   induction; the checked-addition model mirrors the C++ core's
   fail-closed overflow behavior at a fixed bound. *)

Require Import Arith Lia.

Theorem add_0_r : forall n, n + 0 = n.
Proof. intros n. lia. Qed.

Theorem add_succ_r : forall n m, n + S m = S (n + m).
Proof. intros n m. lia. Qed.

Theorem add_comm' : forall n m, n + m = m + n.
Proof. intros n m. lia. Qed.

Theorem add_assoc' : forall n m k, n + (m + k) = (n + m) + k.
Proof. intros n m k. lia. Qed.

Theorem mul_0_r : forall n, n * 0 = 0.
Proof. intros n. lia. Qed.

Theorem mul_succ_r : forall n m, n * S m = n * m + n.
Proof. intros n m. lia. Qed.

Theorem mul_comm' : forall n m, n * m = m * n.
Proof. intros n m. lia. Qed.

Theorem mul_add_distr : forall n m k, n * (m + k) = n * m + n * k.
Proof. intros n m k. lia. Qed.

(* Checked addition: the exact sum is returned only below the bound;
   otherwise the operation reports absence. This is the mathematical
   model of the C++ checked_add fail-closed behavior. *)

Definition bound : nat := 9223372036854775808. (* 2^63 *)

Definition checked_add (n m : nat) : option nat :=
  if n + m <? bound then Some (n + m) else None.

Theorem checked_add_some : forall n m s,
  checked_add n m = Some s -> s = n + m /\ n + m < bound.
Proof.
  intros n m s H. unfold checked_add in H.
  destruct (Nat.ltb_spec (n + m) bound) as [Hlt | Hge].
  - inversion H. subst. split; [reflexivity | exact Hlt].
  - discriminate H.
Qed.

Theorem checked_add_none : forall n m,
  checked_add n m = None -> bound <= n + m.
Proof.
  intros n m H. unfold checked_add in H.
  destruct (Nat.ltb_spec (n + m) bound) as [Hlt | Hge].
  - discriminate H.
  - exact Hge.
Qed.

Theorem checked_add_exact : forall n m,
  n + m < bound -> checked_add n m = Some (n + m).
Proof.
  intros n m H. unfold checked_add.
  destruct (Nat.ltb_spec (n + m) bound) as [Hlt | Hge].
  - reflexivity.
  - lia.
Qed.

(* Theorems in this file: 11. Verified by kernel: 0 (UNCHECKED). *)
