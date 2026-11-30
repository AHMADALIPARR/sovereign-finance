(* PutCallParity.v — discounted European put-call parity over Q (SF-009). *)
(* The bare identity C - P = S - K*d is proved in NoArbitrage.v; this
   file supplies the MODEL: what the discount factor d is, why it is
   the inverse of compounding, the payoff replication argument
   (long call minus long put replicates long stock minus strike), and
   the discounted parity that follows from it. All amounts and the
   discount factor are exact rationals (Q); no real exponentials or
   logarithms are used anywhere here. *)
(* SPDX-License-Identifier: AGPL-3.0-only *)
(* Copyright (C) 2026 AHMADALIPARR *)

From Coq Require Import QArith Qring Qpower.
From SovereignFinance Require Import CompoundInterest.
Open Scope Q_scope.

(* The discount factor for n periods at per-period rate r:
   d = 1 / (1 + r)^n. It is the present value of 1 paid in n periods. *)
Definition discount_factor (r : Q) (n : nat) : Q :=
  / qpow (1 + r) n.

(* d is the inverse of compounding: discounting then compounding
   returns the original amount. *)
Theorem discount_factor_inv :
  forall r n, ~ ((1 + r) == 0)%Q ->
    (discount_factor r n * qpow (1 + r) n == 1)%Q.
Proof.
  intros r n Hr. unfold discount_factor.
  rewrite Qmult_comm. apply Qmult_inv_r.
  apply qpow_neq_0. exact Hr.
Qed.

(* Present value of the strike K, grown back, is K again. *)
Theorem present_value_forward :
  forall K r n, ~ ((1 + r) == 0)%Q ->
    (K * discount_factor r n * qpow (1 + r) n == K)%Q.
Proof.
  intros K r n Hr.
  pose proof (discount_factor_inv r n Hr) as Hd.
  assert (Heq : (K * discount_factor r n * qpow (1 + r) n
                 == K * (discount_factor r n * qpow (1 + r) n))%Q)
    by ring.
  rewrite Heq, Hd. ring.
Qed.

(* European payoffs at expiry, decided by whether S exceeds K. *)
Definition call_payoff (S K : Q) : Q :=
  if Qlt_le_dec K S then S - K else 0.

Definition put_payoff (S K : Q) : Q :=
  if Qlt_le_dec S K then K - S else 0.

(* Replication at expiry: long call minus long put pays exactly
   S - K in every state (S >= K and S < K). *)
Theorem payoff_identity :
  forall S K, (call_payoff S K - put_payoff S K == S - K)%Q.
Proof.
  intros S K. unfold call_payoff, put_payoff.
  destruct (Qlt_le_dec K S) as [Hlt|Hle];
  destruct (Qlt_le_dec S K) as [Hlt2|Hle2].
  - exfalso.
    assert (Hlt3 : (S < S)%Q).
    { apply (Qlt_trans _ K _); assumption. }
    apply (Qlt_irrefl S). exact Hlt3.
  - ring.
  - ring.
  - assert (Heq : (S == K)%Q).
    { apply Qle_antisym; assumption. }
    rewrite Heq. ring.
Qed.

(* Discounted put-call parity, from the replication hypothesis:
   if the call price C is the stock minus the discounted strike
   plus the put price, then C - P equals the stock minus the
   discounted strike. *)
Theorem discounted_put_call_parity :
  forall C P S K r n,
    (C == S - K * discount_factor r n + P)%Q ->
    (C - P == S - K * discount_factor r n)%Q.
Proof. intros C P S K r n H. rewrite H. ring. Qed.

(* What payoff replication alone gives: the discounted net payoff
   equals the discounted difference (S - K). Note this is (S - K) * d,
   not S - K * d: discounting the net payoff discounts the stock leg
   too. The parity S - K * d needs one more step -- the present value
   of the stock payoff is the spot price S itself, not S * d -- which
   is the no-arbitrage pricing hypothesis made explicit below. *)
Theorem discounted_net_payoff :
  forall S K r n,
    ((call_payoff S K - put_payoff S K) * discount_factor r n
     == (S - K) * discount_factor r n)%Q.
Proof.
  intros S K r n.
  exact (Qmult_comp _ _ (payoff_identity S K) _ _ (Qeq_refl _)).
Qed.

(* Parity from payoff replication, with the pricing hypotheses
   stated explicitly. pv is a present-value operator on expiry
   payoffs. The hypotheses are the model, not the conclusion:
   (0) pv depends only on the amount (it respects Qeq);
   (1) pv is linear on differences (no-arbitrage pricing);
   (2) the present value of the stock payoff is the spot price S
       (the stock is traded today at S);
   (3) the present value of a certain K at expiry is K * d.
   Given the option position is worth the present value of its net
   payoff, parity follows from payoff_identity. *)
Theorem put_call_parity_from_payoffs :
  forall (pv : Q -> Q) C P S K r n,
    (forall X Y, (X == Y)%Q -> (pv X == pv Y)%Q) ->
    (forall X Y, (pv (X - Y) == pv X - pv Y)%Q) ->
    (pv S == S)%Q ->
    (pv K == K * discount_factor r n)%Q ->
    (C - P == pv (call_payoff S K - put_payoff S K))%Q ->
    (C - P == S - K * discount_factor r n)%Q.
Proof.
  intros pv C P S K r n Hresp Hlin Hstock Hcash Hrep.
  rewrite Hrep.
  assert (Heq : (pv (call_payoff S K - put_payoff S K)
                  == pv (S - K))%Q)
    by (apply Hresp; apply payoff_identity).
  rewrite Heq. rewrite Hlin, Hstock, Hcash. ring.
Qed.

(* Concrete example: S = 10, K = 8, r = 1, n = 1, so d = 1/2 and
   C - P = 10 - 8/2 = 6. *)
Example discounted_parity_example :
  (10 - 8 * discount_factor 1 1 == 6)%Q.
Proof. vm_compute. reflexivity. Qed.

(* NEGATIVE regression test: the UNDISCOUNTED parity is false.
   With the same numbers, S - K = 2, but the discounted parity
   gives 6; claiming C - P = S - K contradicts the model. *)
Theorem discounted_parity_not_undiscounted :
  ~ ((10 - 8 * discount_factor 1 1 == 10 - 8)%Q).
Proof.
  intro H. vm_compute in H. unfold Qeq in H. simpl in H. discriminate.
Qed.

Print Assumptions discount_factor_inv.
Print Assumptions present_value_forward.
Print Assumptions payoff_identity.
Print Assumptions discounted_put_call_parity.
Print Assumptions discounted_net_payoff.
Print Assumptions put_call_parity_from_payoffs.
Print Assumptions discounted_parity_not_undiscounted.

(* Print Assumptions for the remaining theorems/lemmas. *)
Print Assumptions discounted_parity_example.
