(* CompoundInterest.v — compound interest over exact Q (SF-010). *)
(* A balance compounds by the recurrence a_{n+1} = a_n * (1 + r);
   the closed form is a * (1 + r)^n. The power is a nat-recursive
   qpow, with a proved bridge to the stdlib Qpower, so every induction
   step is a plain simpl/ring step and no Z.of_nat friction leaks
   into the financial theorems. *)
(* SPDX-License-Identifier: AGPL-3.0-only *)
(* Copyright (C) 2026 AHMADALIPARR *)

From Coq Require Import QArith Qring Qpower Lia.
Open Scope Q_scope.

(* Nat-recursive power. *)
Fixpoint qpow (q : Q) (n : nat) : Q :=
  match n with
  | O => 1
  | S n' => qpow q n' * q
  end.

Lemma qpow_succ : forall q n, (qpow q (S n) == qpow q n * q)%Q.
Proof. intros q n. simpl. ring. Qed.

(* Bridge to the stdlib Qpower (Coq.QArith.Qpower, notation q ^ z). *)
Lemma Qpower_succ_nonneg : forall q z, (0 <= z)%Z ->
  (q ^ (z + 1) == q ^ z * q)%Q.
Proof.
  intros q z Hz. destruct z as [|p|p].
  - simpl. ring.
  - replace (Zpos p + 1)%Z with (Zpos (p + 1)%positive) by lia.
    unfold Qpower. rewrite Qpower_plus_positive. simpl. ring.
  - exfalso. simpl in Hz. destruct (Hz eq_refl).
Qed.

Lemma qpow_Qpower : forall q n, (qpow q n == q ^ Z.of_nat n)%Q.
Proof.
  intros q n. induction n as [|n IH].
  - simpl. reflexivity.
  - rewrite qpow_succ. rewrite IH.
    replace (Z.of_nat (S n)) with (Z.of_nat n + 1)%Z by (simpl; lia).
    rewrite Qpower_succ_nonneg by (apply Nat2Z.is_nonneg).
    ring.
Qed.

Lemma qpow_neq_0 : forall q n, ~ (q == 0)%Q -> ~ (qpow q n == 0)%Q.
Proof. intros q n Hq. rewrite qpow_Qpower. apply Qpower_not_0. exact Hq. Qed.

Lemma qpow_1 : forall n, (qpow 1 n == 1)%Q.
Proof. induction n as [|n IH]; simpl; [ring | rewrite IH; ring]. Qed.

Lemma qpow_pos : forall q n, (0 <= q)%Q -> (0 <= qpow q n)%Q.
Proof.
  intros q n Hq. induction n as [|n IH]; simpl.
  - unfold Qle. simpl. lia.
  - apply Qmult_le_0_compat; assumption.
Qed.

(* Compound interest: recurrence and closed form. *)
Fixpoint compound_rec (a r : Q) (n : nat) : Q :=
  match n with
  | O => a
  | S n' => compound_rec a r n' * (1 + r)
  end.

Definition compound_closed (a r : Q) (n : nat) : Q :=
  a * qpow (1 + r) n.

Theorem compound_recurrence :
  forall a r n,
    (compound_rec a r (S n) == compound_rec a r n * (1 + r))%Q.
Proof. intros a r n. simpl. ring. Qed.

Theorem compound_closed_form :
  forall a r n, (compound_rec a r n == compound_closed a r n)%Q.
Proof.
  intros a r n. induction n as [|n IH].
  - unfold compound_closed. simpl. ring.
  - change (compound_rec a r (S n))
      with (compound_rec a r n * (1 + r)).
    change (compound_closed a r (S n))
      with (a * qpow (1 + r) (S n)).
    rewrite qpow_succ. rewrite IH.
    unfold compound_closed. ring.
Qed.

Theorem compound_closed_Qpower :
  forall a r n,
    (compound_closed a r n == a * (1 + r) ^ Z.of_nat n)%Q.
Proof.
  intros a r n. unfold compound_closed. rewrite qpow_Qpower. ring.
Qed.

Theorem compound_zero_rate :
  forall a n, (compound_rec a 0 n == a)%Q.
Proof.
  intros a n. induction n as [|n IH]; simpl.
  - ring.
  - rewrite IH. ring.
Qed.

Theorem compound_nonneg :
  forall a r n, (0 <= a)%Q -> (0 <= r)%Q ->
    (0 <= compound_rec a r n)%Q.
Proof.
  intros a r n Ha Hr. rewrite compound_closed_form.
  unfold compound_closed.
  apply Qmult_le_0_compat; [exact Ha |].
  apply qpow_pos.
  assert (H01 : (0 <= 1)%Q) by (unfold Qle; simpl; lia).
  assert (H10 : (1 + 0 == 1)%Q) by ring.
  apply Qle_trans with (1 + 0)%Q.
  - rewrite H10. exact H01.
  - apply (proj2 (Qplus_le_r 0 r 1)). exact Hr.
Qed.

(* Concrete example: 100 at 10% for 2 periods is 121. *)
Example compound_example :
  (compound_rec 100 (1 / 10) 2 == 121)%Q.
Proof. vm_compute. reflexivity. Qed.

(* NEGATIVE regression test: compound interest is NOT simple interest.
   100 at 10% for 2 periods is 121, not 100 * (1 + 2 * 10%) = 120. *)
Theorem compound_not_simple_interest :
  ~ (compound_rec 100 (1 / 10) 2 == 100 * (1 + 2 * (1 / 10)))%Q.
Proof.
  intro H. vm_compute in H. unfold Qeq in H. simpl in H. discriminate.
Qed.

Print Assumptions qpow_Qpower.
Print Assumptions compound_closed_form.
Print Assumptions compound_zero_rate.
Print Assumptions compound_nonneg.
Print Assumptions compound_not_simple_interest.

(* Print Assumptions for the remaining theorems/lemmas. *)
Print Assumptions Qpower_succ_nonneg.
Print Assumptions compound_closed_Qpower.
Print Assumptions compound_example.
Print Assumptions compound_recurrence.
Print Assumptions qpow_1.
Print Assumptions qpow_neq_0.
Print Assumptions qpow_pos.
Print Assumptions qpow_succ.
