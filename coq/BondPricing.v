(* BondPricing.v — coupon-bond pricing over exact Q (SF-012). *)
(* A bond paying coupon C at each of n periods and principal F at
   maturity is worth the sum of the discounted coupons plus the
   discounted principal. The development proves the geometric closed
   form C * d * (1 - d^n) / (1 - d) + F * d^n (d the one-period
   discount factor) for r <> 0, and the zero-rate boundary case:
   at r = 0 the price is n * C + F, coupons plus principal. *)
(* SPDX-License-Identifier: AGPL-3.0-only *)
(* Copyright (C) 2026 AHMADALIPARR *)

From Coq Require Import QArith Qring Qpower List.
Import ListNotations.
From Coq Require Import Lia.
From SovereignFinance Require Import CompoundInterest.
Open Scope Q_scope.

Definition bond_discount (r : Q) (t : nat) : Q := / qpow (1 + r) t.

(* Sum of the discounted coupons C * d^t for t = 1..n. *)
Fixpoint coupon_sum (r C : Q) (n : nat) : Q :=
  match n with
  | O => 0
  | S n' => coupon_sum r C n' + C * bond_discount r (S n')
  end.

Definition bond_price (r C F : Q) (n : nat) : Q :=
  coupon_sum r C n + F * bond_discount r n.

Lemma bond_discount_1 :
  forall r, (bond_discount r 1 == / (1 + r))%Q.
Proof.
  intros r. unfold bond_discount. rewrite qpow_succ.
  simpl (qpow (1 + r) 0).
  assert (E : ((1 * (1 + r))%Q == (1 + r))%Q) by ring.
  rewrite E. reflexivity.
Qed.

Lemma bond_discount_neq_1 :
  forall r, ~ (r == 0)%Q -> ~ ((1 + r) == 0)%Q ->
    ~ (bond_discount r 1 == 1)%Q.
Proof.
  intros r Hr0 Hr1 Heq.
  rewrite bond_discount_1 in Heq.
  assert (Hm2 : ((1 + r) * / (1 + r) == 1)%Q).
  { apply Qmult_inv_r. exact Hr1. }
  pose proof (Qmult_comp _ _ (Qeq_refl (1 + r)) _ _ Heq) as Hm.
  rewrite Hm2 in Hm.
  assert (E : (((1 + r) * 1)%Q == (1 + r))%Q) by ring.
  rewrite E in Hm.
  assert (H1 : ((1 + r) == 1)%Q) by (symmetry; exact Hm).
  assert (He : ((1 + r) - 1 == 1 - 1)%Q).
  { exact (Qminus_comp _ _ H1 _ _ (Qeq_refl _)). }
  assert (E1 : (((1 + r) - 1)%Q == r)%Q) by ring.
  assert (E2 : ((1 - 1)%Q == 0)%Q) by ring.
  rewrite E1, E2 in He.
  apply Hr0. exact He.
Qed.

Lemma bond_discount_pow :
  forall r t, (bond_discount r t == qpow (bond_discount r 1) t)%Q.
Proof.
  intros r t. induction t as [|t IH].
  - unfold bond_discount. simpl. reflexivity.
  - assert (Hstep : (bond_discount r (S t)
                     == bond_discount r t * bond_discount r 1)%Q).
    { assert (E1 : (bond_discount r (S t)
                    == / (qpow (1 + r) t * (1 + r)))%Q).
      { unfold bond_discount. rewrite qpow_succ. ring. }
      assert (E2 : (/ (qpow (1 + r) t * (1 + r))
                    == bond_discount r t * bond_discount r 1)%Q).
      { rewrite Qinv_mult_distr.
        assert (F1 : (/ qpow (1 + r) t == bond_discount r t)%Q)
          by reflexivity.
        assert (F2 : (/ (1 + r) == bond_discount r 1)%Q).
        { rewrite bond_discount_1. reflexivity. }
        rewrite F1, F2. ring. }
      rewrite E1. exact E2. }
    rewrite Hstep. rewrite IH. rewrite qpow_succ. ring.
Qed.

(* Geometric closed form for the coupon sum. *)
Theorem coupon_sum_closed :
  forall r C n, ~ (r == 0)%Q -> ~ ((1 + r) == 0)%Q ->
    (coupon_sum r C n
     == C * bond_discount r 1
        * (1 - qpow (bond_discount r 1) n)
        / (1 - bond_discount r 1))%Q.
Proof.
  intros r C n Hr0 Hr1.
  assert (Hd1 : ~ ((1 - bond_discount r 1) == 0)%Q).
  { intro Hc. apply (bond_discount_neq_1 r Hr0 Hr1).
    assert (E : ((1 - bond_discount r 1) + bond_discount r 1
                 == 0 + bond_discount r 1)%Q).
    { exact (Qplus_comp _ _ Hc _ _ (Qeq_refl _)). }
    assert (E1 : (((1 - bond_discount r 1) + bond_discount r 1)%Q
                  == 1)%Q) by ring.
    assert (E2 : ((0 + bond_discount r 1)%Q
                  == bond_discount r 1)%Q) by ring.
    rewrite E1, E2 in E. symmetry. exact E. }
  induction n as [|n IH].
  - simpl. field. exact Hd1.
  - simpl coupon_sum.
    rewrite bond_discount_pow.
    rewrite qpow_succ.
    rewrite IH.
    field. exact Hd1.
Qed.

Theorem bond_price_closed :
  forall r C F n, ~ (r == 0)%Q -> ~ ((1 + r) == 0)%Q ->
    (bond_price r C F n
     == C * bond_discount r 1
        * (1 - qpow (bond_discount r 1) n)
        / (1 - bond_discount r 1)
        + F * bond_discount r n)%Q.
Proof.
  intros r C F n Hr0 Hr1. unfold bond_price.
  rewrite coupon_sum_closed by assumption. ring.
Qed.

(* Zero-rate boundary case: at r = 0 every discount factor is 1,
   so the price is the sum of the coupons plus the principal. *)
Theorem bond_price_zero_rate :
  forall C F n,
    (bond_price 0 C F n == (Z.of_nat n # 1) * C + F)%Q.
Proof.
  intros C F n.
  assert (Hc : forall m, (coupon_sum 0 C m == (Z.of_nat m # 1) * C)%Q).
  { induction m as [|m IHm].
    - simpl. ring.
    - simpl coupon_sum.
      assert (Hd : (bond_discount 0 (S m) == 1)%Q).
      { unfold bond_discount. rewrite qpow_1. reflexivity. }
      rewrite Hd. rewrite IHm.
      assert (Heq : ((Z.of_nat (S m) # 1)
                     == (Z.of_nat m # 1) + 1)%Q).
      { unfold Qeq. simpl. lia. }
      rewrite Heq. ring. }
  unfold bond_price. rewrite Hc.
  assert (Hd0 : (bond_discount 0 n == 1)%Q).
  { unfold bond_discount. rewrite qpow_1. reflexivity. }
  rewrite Hd0. ring.
Qed.

(* Concrete example: r = 0, C = 5, F = 100, n = 10: price 150. *)
Example bond_price_zero_rate_example :
  (bond_price 0 5 100 10 == 150)%Q.
Proof.
  rewrite bond_price_zero_rate. vm_compute. reflexivity.
Qed.

(* NEGATIVE regression test: the zero-rate price is NOT the coupons
   alone. Forgetting the principal (price = 50) is false; the
   principal 100 is part of the price. *)
Theorem bond_price_zero_rate_needs_principal :
  ~ (bond_price 0 5 100 10 == 50)%Q.
Proof.
  intro H.
  pose proof (bond_price_zero_rate 5 100 10) as Hz.
  rewrite Hz in H.
  vm_compute in H. unfold Qeq in H. simpl in H. discriminate.
Qed.

Print Assumptions bond_discount_pow.
Print Assumptions coupon_sum_closed.
Print Assumptions bond_price_closed.
Print Assumptions bond_price_zero_rate.
Print Assumptions bond_price_zero_rate_needs_principal.

(* Print Assumptions for the remaining theorems/lemmas. *)
Print Assumptions bond_discount_1.
Print Assumptions bond_discount_neq_1.
Print Assumptions bond_price_zero_rate_example.
