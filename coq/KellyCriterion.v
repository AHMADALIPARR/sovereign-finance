(* KellyCriterion.v — Kelly criterion over exact Q and over R (SF-014). *)
(* A gamble pays b:1 with probability p and loses the stake with
   probability q = 1 - p.  The Kelly fraction f* = (b*p - q)/b is the
   unconstrained optimum of the log-growth objective
     g(f) = p * ln(1 + b*f) + q * ln(1 - f).
   The Q part (fraction arithmetic, boundary classification, marginal
   gain and its first-order condition) is closed under the global
   context.  The R part (concavity of ln and of g, optimality of f*,
   boundary cases) uses the standard classical Coq.Reals axioms
   (ClassicalDedekindReals, FunctionalExtensionality, Classical_Prop)
   via Coq.Reals.Rpower; those theorems are NOT closed and are flagged
   as such in the receipts and ledger.  No ad-hoc axioms are used. *)
(* SPDX-License-Identifier: AGPL-3.0-only *)
(* Copyright (C) 2026 AHMADALIPARR *)

From Coq Require Import QArith Qring Qround Qpower Lia.
From Coq Require Import Reals Lra.
Open Scope Q_scope.

(* ------------------------------------------------------------------ *)
(* Q helpers.                                                          *)
(* ------------------------------------------------------------------ *)

Lemma Qlt_0_1 : (0 < 1)%Q.
Proof. unfold Qlt. simpl. lia. Qed.

(* Common denominator for a difference of quotients. *)
Lemma Qdiv_sub_common : forall (X Y A B : Q),
  ~ (A == 0)%Q -> ~ (B == 0)%Q ->
  ((X / A - Y / B)%Q == (X * B - Y * A) / (A * B))%Q.
Proof.
  intros X Y A B HA HB. unfold Qdiv. rewrite Qinv_mult_distr.
  assert (EA : ((A * / A)%Q == 1)%Q) by (apply Qmult_inv_r; exact HA).
  assert (EB : ((B * / B)%Q == 1)%Q) by (apply Qmult_inv_r; exact HB).
  assert (E' : (((X * B - Y * A) * (/ A * / B))%Q
                == (X * / A) * (B * / B) - (Y * / B) * (A * / A))%Q)
    by ring.
  rewrite E', EA, EB. ring.
Qed.

Lemma Qdiv_neq_0 : forall x y, ~ (x == 0)%Q -> ~ (y == 0)%Q ->
  ~ ((x / y)%Q == 0)%Q.
Proof.
  intros x y Hx Hy Heq. unfold Qdiv in Heq.
  destruct (Qmult_integral _ _ Heq) as [H1|H1].
  - apply Hx. exact H1.
  - assert (H2 : ((/ y * y)%Q == 1)%Q).
    { rewrite Qmult_comm. apply Qmult_inv_r. exact Hy. }
    rewrite H1 in H2.
    assert (E : ((0 * y)%Q == 0)%Q) by ring.
    rewrite E in H2. unfold Qeq in H2. simpl in H2. discriminate H2.
Qed.

(* ------------------------------------------------------------------ *)
(* Q part: Kelly fraction, boundary classification, marginal gain.     *)
(* ------------------------------------------------------------------ *)

(* The unconstrained Kelly fraction. *)
Definition kelly_fraction (b p q : Q) : Q := (b * p - q) / b.

(* Marginal log-growth gain (rational analogue of g'(f)):
   d/df [p*ln(1+b*f) + q*ln(1-f)] = b*p/(1+b*f) - q/(1-f). *)
Definition kelly_marginal (b p q f : Q) : Q :=
  (b * p) / (1 + b * f) - q / (1 - f).

(* f* <= 0 iff the edge b*p - q is non-positive. *)
Theorem kelly_fraction_nonpos :
  forall b p q, (0 < b)%Q ->
    ((kelly_fraction b p q <= 0)%Q <-> (b * p <= q)%Q).
Proof.
  intros b p q Hb. unfold kelly_fraction.
  assert (Hinv : (0 < / b)%Q) by (apply Qinv_lt_0_compat; exact Hb).
  assert (H0 : ((0 * / b)%Q == 0)%Q) by ring.
  assert (Hiff1 : (((b * p - q) / b <= 0)%Q <-> (b * p - q <= 0)%Q)).
  { unfold Qdiv.
    pose proof (Qmult_le_r (b * p - q) 0 (/ b) Hinv) as Hm.
    rewrite H0 in Hm. exact Hm. }
  assert (Hiff2 : ((b * p - q <= 0)%Q <-> (b * p <= q)%Q)).
  { split.
    - intro Hle. apply (proj2 (Qle_minus_iff (b * p) q)).
      assert (E : ((q + - (b * p))%Q == (0 + - (b * p - q)))%Q) by ring.
      rewrite E. apply (proj1 (Qle_minus_iff (b * p - q) 0)). exact Hle.
    - intro Hle. apply (proj2 (Qle_minus_iff (b * p - q) 0)).
      assert (E : ((0 + - (b * p - q))%Q == (q + - (b * p)))%Q) by ring.
      rewrite E. apply (proj1 (Qle_minus_iff (b * p) q)). exact Hle. }
  split.
  - intro H. apply (proj1 Hiff2). apply (proj1 Hiff1). exact H.
  - intro H. apply (proj2 Hiff1). apply (proj2 Hiff2). exact H.
Qed.

(* f* >= 1 iff the edge b*p - q is at least the stake b. *)
Theorem kelly_fraction_ge_one :
  forall b p q, (0 < b)%Q ->
    ((1 <= kelly_fraction b p q)%Q <-> (b <= b * p - q)%Q).
Proof.
  intros b p q Hb. unfold kelly_fraction.
  assert (Hinv : (0 < / b)%Q) by (apply Qinv_lt_0_compat; exact Hb).
  assert (Hb0 : ~ (b == 0)%Q).
  { intro Heq. rewrite Heq in Hb. apply (Qlt_irrefl 0). exact Hb. }
  assert (H1 : ((b * / b)%Q == 1)%Q) by (apply Qmult_inv_r; exact Hb0).
  pose proof (Qmult_le_r b (b * p - q) (/ b) Hinv) as Hm.
  rewrite H1 in Hm. unfold Qdiv. exact Hm.
Qed.

(* First-order condition: the marginal gain vanishes at f*. *)
Theorem kelly_marginal_zero :
  forall b p q,
    (0 < b)%Q -> (0 < p)%Q -> (0 < q)%Q -> (p + q == 1)%Q ->
    (0 < b * p - q)%Q -> (b * p - q < b)%Q ->
    (kelly_marginal b p q (kelly_fraction b p q) == 0)%Q.
Proof.
  intros b p q Hb Hp Hq Hpq Hlo Hhi.
  assert (Hb0 : ~ (b == 0)%Q).
  { intro Heq. rewrite Heq in Hb. apply (Qlt_irrefl 0). exact Hb. }
  assert (Hp0 : ~ (p == 0)%Q).
  { intro Heq. rewrite Heq in Hp. apply (Qlt_irrefl 0). exact Hp. }
  assert (Hq0 : ~ (q == 0)%Q).
  { intro Heq. rewrite Heq in Hq. apply (Qlt_irrefl 0). exact Hq. }
  assert (H1b : (0 < 1 + b)%Q).
  { apply (Qlt_le_trans _ 1 _).
    - exact Qlt_0_1.
    - apply (proj2 (Qplus_le_r 0 b 1)).
      apply Qle_lteq. left. exact Hb. }
  assert (H1b0 : ~ ((1 + b) == 0)%Q).
  { intro Heq. rewrite Heq in H1b. apply (Qlt_irrefl 0). exact H1b. }
  (* 1 + b*f* = p*(1+b). *)
  assert (E1 : ((1 + b * kelly_fraction b p q)%Q == p * (1 + b))%Q).
  { unfold kelly_fraction.
    assert (Eb : ((b * ((b * p - q) / b))%Q == (b * p - q))%Q).
    { unfold Qdiv.
      assert (E : ((b * ((b * p - q) * / b))%Q
                   == (b * p - q) * (b * / b))%Q) by ring.
      rewrite E. rewrite Qmult_inv_r by exact Hb0. ring. }
    rewrite Eb.
    assert (Ep : (p == 1 - q)%Q).
    { assert (E : (p == (p + q) - q)%Q) by ring.
      rewrite E. rewrite Hpq. ring. }
    rewrite Ep. ring. }
  (* 1 - f* = q*(1+b)/b. *)
  assert (E3 : ((1 - kelly_fraction b p q)%Q == q * (1 + b) / b)%Q).
  { unfold kelly_fraction.
    assert (E : ((1 - (b * p - q) / b)%Q
                 == ((b - (b * p - q)) * / b))%Q).
    { unfold Qdiv.
      assert (E' : ((1 - (b * p - q) * / b)%Q
                    == ((b - (b * p - q)) * / b))%Q).
      { assert (E'' : ((b - (b * p - q))%Q == b * (1 - (b * p - q) * / b))%Q).
        { assert (F : ((b * (1 - (b * p - q) * / b))%Q
                       == b - (b * p - q) * (b * / b))%Q) by ring.
          rewrite F. rewrite Qmult_inv_r by exact Hb0. ring. }
        rewrite E''. field. exact Hb0. }
      exact E'. }
    rewrite E.
    assert (E4 : ((b - (b * p - q))%Q == q * (1 + b))%Q).
    { assert (Epq : ((1 - p)%Q == q)%Q).
      { assert (E6 : ((1 - p)%Q == (p + q) - p)%Q) by (rewrite Hpq; ring).
        rewrite E6. ring. }
      assert (E5 : ((b - (b * p - q))%Q == b * (1 - p) + q)%Q) by ring.
      rewrite E5, Epq. ring. }
    rewrite E4. unfold Qdiv. ring. }
  assert (HA : ~ ((1 + b * kelly_fraction b p q) == 0)%Q).
  { rewrite E1. intro Hc.
    destruct (Qmult_integral _ _ Hc) as [H1|H1].
    - apply Hp0. exact H1.
    - apply H1b0. exact H1. }
  assert (HB : ~ ((1 - kelly_fraction b p q) == 0)%Q).
  { rewrite E3. apply Qdiv_neq_0; [| exact Hb0].
    intro Hc. destruct (Qmult_integral _ _ Hc) as [H1|H1].
    - apply Hq0. exact H1.
    - apply H1b0. exact H1. }
  (* The marginal at f* is (X*B - Y*A)/(A*B) with X*B = Y*A. *)
  assert (Hnum : (((b * p) * (1 - kelly_fraction b p q)
                   == q * (1 + b * kelly_fraction b p q))%Q)).
  { rewrite E1, E3. unfold Qdiv.
    assert (E : (((b * p) * ((q * (1 + b)) * / b))%Q
                 == (p * q * (1 + b)) * (b * / b))%Q) by ring.
    rewrite E. rewrite Qmult_inv_r by exact Hb0. ring. }
  unfold kelly_marginal.
  rewrite (Qdiv_sub_common (b * p) q
             (1 + b * kelly_fraction b p q)
             (1 - kelly_fraction b p q) HA HB).
  rewrite Hnum.
  assert (E2 : ((q * (1 + b * kelly_fraction b p q)
                 - q * (1 + b * kelly_fraction b p q))%Q == 0)%Q)
    by ring.
  rewrite E2. unfold Qdiv. ring.
Qed.

(* Sign of the marginal gain: positive left of f*, negative right. *)
Theorem kelly_marginal_sign_left :
  forall b p q f,
    (0 < b)%Q -> (0 < p)%Q -> (0 < q)%Q -> (p + q == 1)%Q ->
    (0 <= f)%Q -> (f < 1)%Q ->
    (f < kelly_fraction b p q)%Q ->
    (0 < kelly_marginal b p q f)%Q.
Proof.
  intros b p q f Hb Hp Hq Hpq Hf0 Hf1 Hflt.
  assert (Hb0 : ~ (b == 0)%Q).
  { intro Heq. rewrite Heq in Hb. apply (Qlt_irrefl 0). exact Hb. }
  assert (Hden1 : (0 < 1 + b * f)%Q).
  { apply (Qlt_le_trans _ 1 _).
    - exact Qlt_0_1.
    - apply (proj2 (Qplus_le_r 0 (b * f) 1)).
      apply Qmult_le_0_compat; [apply Qle_lteq; left; exact Hb | exact Hf0]. }
  assert (Hden2 : (0 < 1 - f)%Q).
  { exact (proj1 (Qlt_minus_iff f 1) Hf1). }
  assert (HA : ~ ((1 + b * f) == 0)%Q).
  { intro Heq. rewrite Heq in Hden1. apply (Qlt_irrefl 0). exact Hden1. }
  assert (HB : ~ ((1 - f) == 0)%Q).
  { intro Heq. rewrite Heq in Hden2. apply (Qlt_irrefl 0). exact Hden2. }
  assert (Hnum : (0 < (b * p - q) - b * f)%Q).
  { assert (Hfs : ((b * kelly_fraction b p q)%Q == (b * p - q))%Q).
    { unfold kelly_fraction, Qdiv.
      assert (E : ((b * ((b * p - q) * / b))%Q
                   == (b * p - q) * (b * / b))%Q) by ring.
      rewrite E. rewrite Qmult_inv_r by exact Hb0. ring. }
    assert (Hbf : ((b * f)%Q < (b * p - q))%Q).
    { rewrite <- Hfs.
      apply (proj2 (Qmult_lt_l f (kelly_fraction b p q) b Hb)).
      exact Hflt. }
    exact (proj1 (Qlt_minus_iff (b * f) (b * p - q)) Hbf). }
  assert (Hnum2 : (((b * p) * (1 - f) - q * (1 + b * f))%Q
                   == (b * p - q) - b * f)%Q).
  { assert (E : (((b * p) * (1 - f) - q * (1 + b * f))%Q
                 == (b * p - q) - b * f * (p + q))%Q) by ring.
    rewrite E. rewrite Hpq. ring. }
  unfold kelly_marginal.
  rewrite (Qdiv_sub_common (b * p) q (1 + b * f) (1 - f) HA HB).
  rewrite Hnum2. unfold Qdiv.
  apply Qmult_lt_0_compat; [exact Hnum |].
  apply Qinv_lt_0_compat.
  apply Qmult_lt_0_compat; assumption.
Qed.

Theorem kelly_marginal_sign_right :
  forall b p q f,
    (0 < b)%Q -> (0 < p)%Q -> (0 < q)%Q -> (p + q == 1)%Q ->
    (0 <= f)%Q -> (f < 1)%Q ->
    (kelly_fraction b p q < f)%Q ->
    (kelly_marginal b p q f < 0)%Q.
Proof.
  intros b p q f Hb Hp Hq Hpq Hf0 Hf1 Hfgt.
  assert (Hb0 : ~ (b == 0)%Q).
  { intro Heq. rewrite Heq in Hb. apply (Qlt_irrefl 0). exact Hb. }
  assert (Hden1 : (0 < 1 + b * f)%Q).
  { apply (Qlt_le_trans _ 1 _).
    - exact Qlt_0_1.
    - apply (proj2 (Qplus_le_r 0 (b * f) 1)).
      apply Qmult_le_0_compat; [apply Qle_lteq; left; exact Hb | exact Hf0]. }
  assert (Hden2 : (0 < 1 - f)%Q).
  { exact (proj1 (Qlt_minus_iff f 1) Hf1). }
  assert (HA : ~ ((1 + b * f) == 0)%Q).
  { intro Heq. rewrite Heq in Hden1. apply (Qlt_irrefl 0). exact Hden1. }
  assert (HB : ~ ((1 - f) == 0)%Q).
  { intro Heq. rewrite Heq in Hden2. apply (Qlt_irrefl 0). exact Hden2. }
  assert (Hnum : ((b * p - q) - b * f < 0)%Q).
  { assert (Hfs : ((b * kelly_fraction b p q)%Q == (b * p - q))%Q).
    { unfold kelly_fraction, Qdiv.
      assert (E : ((b * ((b * p - q) * / b))%Q
                   == (b * p - q) * (b * / b))%Q) by ring.
      rewrite E. rewrite Qmult_inv_r by exact Hb0. ring. }
    assert (Hbf : ((b * p - q) < b * f)%Q).
    { rewrite <- Hfs.
      apply (proj2 (Qmult_lt_l (kelly_fraction b p q) f b Hb)).
      exact Hfgt. }
    apply (proj2 (Qlt_minus_iff ((b * p - q) - b * f) 0)).
    assert (E : ((0 + - ((b * p - q) - b * f))%Q
                 == (b * f - (b * p - q)))%Q) by ring.
    rewrite E.
    apply (proj1 (Qlt_minus_iff (b * p - q) (b * f))).
    exact Hbf. }
  assert (Hnum2 : (((b * p) * (1 - f) - q * (1 + b * f))%Q
                   == (b * p - q) - b * f)%Q).
  { assert (E : (((b * p) * (1 - f) - q * (1 + b * f))%Q
                 == (b * p - q) - b * f * (p + q))%Q) by ring.
    rewrite E. rewrite Hpq. ring. }
  assert (Hdenpos : (0 < (1 + b * f) * (1 - f))%Q).
  { apply Qmult_lt_0_compat; assumption. }
  assert (Hneg : (((b * p - q) - b * f)
                   * / ((1 + b * f) * (1 - f)) < 0)%Q).
  { assert (E : (((b * p - q) - b * f) * / ((1 + b * f) * (1 - f)))%Q
                 < (0 * / ((1 + b * f) * (1 - f)))%Q).
    { apply Qmult_lt_compat_r;
        [apply Qinv_lt_0_compat; exact Hdenpos | exact Hnum]. }
    assert (E0 : ((0 * / ((1 + b * f) * (1 - f)))%Q == 0)%Q) by ring.
    rewrite E0 in E. exact E. }
  unfold kelly_marginal.
  rewrite (Qdiv_sub_common (b * p) q (1 + b * f) (1 - f) HA HB).
  rewrite Hnum2. unfold Qdiv. exact Hneg.
Qed.

(* Concrete Q example: p = 1/4, q = 3/4, b = 1 gives f* = -1/2,
   outside [0,1] — the boundary optimum is 0. *)
Example kelly_fraction_neg_example :
  (kelly_fraction 1 (1 # 4) (3 # 4) == (-1 # 2))%Q.
Proof. vm_compute. reflexivity. Qed.

(* NEGATIVE test: the out-of-range fraction is not >= 0. *)
Theorem kelly_fraction_outside_not_optimal :
  ~ (0 <= kelly_fraction 1 (1 # 4) (3 # 4))%Q.
Proof.
  intro H. vm_compute in H. unfold Qle in H. simpl in H.
  exact (H eq_refl).
Qed.

(* NEGATIVE test (Fail): f* is not 0 in that example. *)
Fail Check (eq_refl : (kelly_fraction 1 (1 # 4) (3 # 4) == 0)%Q).

(* ------------------------------------------------------------------ *)
(* R part: the log-growth objective, its concavity and optimality.     *)
(* Uses Coq.Reals.Rpower (ln, exp).  The standard classical Reals    *)
(* axioms are relied on here; see Print Assumptions below.             *)
(* ------------------------------------------------------------------ *)

Definition kelly_objective (b p q f : R) : R :=
  (p * ln (1 + b * f) + q * ln (1 - f))%R.

Definition kelly_fraction_R (b p q : R) : R := ((b * p - q) / b)%R.

(* ln x <= x - 1, from 1 + (x-1) <= exp (x-1) and exp (ln x) = x. *)
Lemma ln_le : forall x : R, (0 < x)%R -> (ln x <= x - 1)%R.
Proof.
  intros x Hx.
  assert (H := exp_ineq1_le (ln x)).
  rewrite exp_ln in H by exact Hx.
  (* H : 1 + ln x <= x *)
  lra.
Qed.

(* 1 - 1/x <= ln x, from ln_le applied to /x. *)
Lemma ln_ge : forall x : R, (0 < x)%R -> (1 - / x <= ln x)%R.
Proof.
  intros x Hx.
  assert (H := ln_le (/ x) (Rinv_0_lt_compat x Hx)).
  rewrite ln_Rinv in H by exact Hx.
  (* H : - ln x <= / x - 1 *)
  lra.
Qed.

(* Supporting line of ln at x. *)
Lemma ln_support : forall x y : R, (0 < x)%R -> (0 < y)%R ->
  (ln y <= ln x + (y - x) / x)%R.
Proof.
  intros x y Hx Hy.
  assert (Hpos : (0 < y / x)%R).
  { unfold Rdiv. apply Rmult_lt_0_compat;
      [exact Hy | apply Rinv_0_lt_compat; exact Hx]. }
  assert (Hle := ln_le (y / x) Hpos).
  assert (Heq : (ln (y / x) = ln y - ln x)%R).
  { unfold Rdiv. rewrite ln_mult
      by (try exact Hy; apply Rinv_0_lt_compat; exact Hx).
    rewrite ln_Rinv by exact Hx. ring. }
  rewrite Heq in Hle.
  assert (Hdiv : (y / x - 1 = (y - x) / x)%R) by (field; repeat split; lra).
  lra.
Qed.

(* Concavity of ln. *)
Lemma ln_concave : forall (t x y : R),
  (0 <= t)%R -> (t <= 1)%R -> (0 < x)%R -> (0 < y)%R ->
  (t * ln x + (1 - t) * ln y <= ln (t * x + (1 - t) * y))%R.
Proof.
  intros t x y Ht0 Ht1 Hx Hy.
  assert (Hz : (0 < t * x + (1 - t) * y)%R).
  { destruct (Req_dec t 0) as [Ht|Ht].
    - subst t.
      replace ((0 * x + (1 - 0) * y)%R) with y by ring. exact Hy.
    - assert (Htx : (0 < t * x)%R)
        by (apply Rmult_lt_0_compat; [lra | exact Hx]).
      assert (Hty : (0 <= (1 - t) * y)%R)
        by (apply Rmult_le_pos; lra).
      lra. }
  assert (Hsx := ln_support (t * x + (1 - t) * y) x Hz Hx).
  assert (Hsy := ln_support (t * x + (1 - t) * y) y Hz Hy).
  assert (Hmul1 : (t * ln x
                   <= t * (ln (t * x + (1 - t) * y)
                            + (x - (t * x + (1 - t) * y))
                              / (t * x + (1 - t) * y)))%R).
  { apply Rmult_le_compat_l; [exact Ht0 | exact Hsx]. }
  assert (Hmul2 : ((1 - t) * ln y
                   <= (1 - t) * (ln (t * x + (1 - t) * y)
                                  + (y - (t * x + (1 - t) * y))
                                    / (t * x + (1 - t) * y)))%R).
  { apply Rmult_le_compat_l; [lra | exact Hsy]. }
  assert (Hdist : (t * (ln (t * x + (1 - t) * y)
                           + (x - (t * x + (1 - t) * y))
                             / (t * x + (1 - t) * y))
                   + (1 - t) * (ln (t * x + (1 - t) * y)
                                + (y - (t * x + (1 - t) * y))
                                  / (t * x + (1 - t) * y))
                   = ln (t * x + (1 - t) * y))%R).
  { field. repeat split; lra. }
  lra.
Qed.

(* The Kelly objective is concave in f. *)
Theorem kelly_objective_concave :
  forall (b p q t f1 f2 : R),
    (0 < b)%R -> (0 <= p)%R -> (0 <= q)%R ->
    (0 <= t)%R -> (t <= 1)%R ->
    (0 <= f1)%R -> (f1 < 1)%R -> (0 <= f2)%R -> (f2 < 1)%R ->
    (t * kelly_objective b p q f1 + (1 - t) * kelly_objective b p q f2
     <= kelly_objective b p q (t * f1 + (1 - t) * f2))%R.
Proof.
  intros b p q t f1 f2 Hb Hp Hq Ht0 Ht1 Hf10 Hf11 Hf20 Hf21.
  unfold kelly_objective.
  assert (Ha1 : (0 < 1 + b * f1)%R)
    by (assert (0 <= b * f1)%R by (apply Rmult_le_pos; lra); lra).
  assert (Ha2 : (0 < 1 + b * f2)%R)
    by (assert (0 <= b * f2)%R by (apply Rmult_le_pos; lra); lra).
  assert (Hb1 : (0 < 1 - f1)%R) by lra.
  assert (Hb2 : (0 < 1 - f2)%R) by lra.
  assert (Hc1 := ln_concave t (1 + b * f1) (1 + b * f2) Ht0 Ht1 Ha1 Ha2).
  assert (Hc2 := ln_concave t (1 - f1) (1 - f2) Ht0 Ht1 Hb1 Hb2).
  assert (E1 : (t * (1 + b * f1) + (1 - t) * (1 + b * f2)
                = 1 + b * (t * f1 + (1 - t) * f2))%R) by ring.
  assert (E2 : (t * (1 - f1) + (1 - t) * (1 - f2)
                = 1 - (t * f1 + (1 - t) * f2))%R) by ring.
  rewrite E1 in Hc1. rewrite E2 in Hc2.
  assert (Hp1 : (p * (t * ln (1 + b * f1) + (1 - t) * ln (1 + b * f2))
                 <= p * ln (1 + b * (t * f1 + (1 - t) * f2)))%R).
  { apply Rmult_le_compat_l; [exact Hp | exact Hc1]. }
  assert (Hq1 : (q * (t * ln (1 - f1) + (1 - t) * ln (1 - f2))
                 <= q * ln (1 - (t * f1 + (1 - t) * f2)))%R).
  { apply Rmult_le_compat_l; [exact Hq | exact Hc2]. }
  lra.
Qed.

(* Interior optimum: when 0 < fstar < 1, g(f) <= g(fstar) for all f in
   [0,1).  Proved by the ln-trick: g(f) - g(fstar) = p*ln A + q*ln B
   with A = (1+b*f)/(1+b*fstar) and B = (1-f)/(1-fstar), and
   p*(A-1) + q*(B-1) = (f - fstar) * (b*p/(1+b*fstar) - q/(1-fstar))
   = 0 by the first-order condition. *)
Theorem kelly_optimal_interior :
  forall (b p q f : R),
    (0 < b)%R -> (0 < p)%R -> (p < 1)%R -> (q = 1 - p)%R ->
    (0 < b * p - q)%R -> (b * p - q < b)%R ->
    (0 <= f)%R -> (f < 1)%R ->
    (kelly_objective b p q f
     <= kelly_objective b p q (kelly_fraction_R b p q))%R.
Proof.
  intros b p q f Hb Hp Hp1 Hq Hlo Hhi Hf0 Hf1.
  set (fs := kelly_fraction_R b p q).
  assert (Hq0 : (0 < q)%R) by (rewrite Hq; lra).
  assert (Hq1 : (q < 1)%R) by (rewrite Hq; lra).
  assert (Hp0 : p <> 0%R) by lra.
  assert (Hq0' : q <> 0%R) by lra.
  assert (Hb0 : b <> 0%R) by lra.
  assert (H1b : (1 + b <> 0)%R) by lra.
  assert (Hfs0 : (0 < fs)%R).
  { unfold fs, kelly_fraction_R, Rdiv.
    apply Rmult_lt_0_compat; [exact Hlo | apply Rinv_0_lt_compat; exact Hb]. }
  assert (Hfs1 : (fs < 1)%R).
  { unfold fs, kelly_fraction_R.
    apply (Rmult_lt_reg_r b); [exact Hb |].
    rewrite Rmult_1_l.
    assert (E : (((b * p - q) / b) * b = b * p - q)%R) by (field; repeat split; lra).
    rewrite E. exact Hhi. }
  assert (HA1 : (0 < 1 + b * f)%R)
    by (assert (0 <= b * f)%R by (apply Rmult_le_pos; lra); lra).
  assert (HA2 : (0 < 1 + b * fs)%R)
    by (assert (0 <= b * fs)%R by (apply Rmult_le_pos; lra); lra).
  assert (HB1 : (0 < 1 - f)%R) by lra.
  assert (HB2 : (0 < 1 - fs)%R) by lra.
  assert (H1bfs : (1 + b * fs <> 0)%R) by lra.
  assert (H1mfs : (1 - fs <> 0)%R) by lra.
  (* First-order condition over R. *)
  assert (Hfoc : (b * p / (1 + b * fs) = q / (1 - fs))%R).
  { assert (E1 : (1 + b * fs = p * (1 + b))%R).
    { unfold fs, kelly_fraction_R.
      assert (Eb : (b * ((b * p - q) / b) = b * p - q)%R) by (field; repeat split; lra).
      rewrite Eb. rewrite Hq. ring. }
    assert (E2 : (1 - fs = q * (1 + b) / b)%R).
    { unfold fs, kelly_fraction_R.
      assert (Eb : ((1 - (b * p - q) / b) = (b - (b * p - q)) / b)%R)
        by (field; repeat split; lra).
      rewrite Eb. rewrite Hq. field. repeat split; lra. }
    rewrite E1, E2.
    assert (Hp1b : (p * (1 + b) <> 0)%R).
    { apply Rmult_integral_contrapositive_currified; assumption. }
    assert (Hq1b : (q * (1 + b) / b <> 0)%R).
    { unfold Rdiv.
      apply Rmult_integral_contrapositive_currified.
      - apply Rmult_integral_contrapositive_currified; assumption.
      - apply Rinv_neq_0_compat. exact Hb0. }
    field. repeat split; assumption. }
  assert (HApos : (0 < (1 + b * f) / (1 + b * fs))%R).
  { unfold Rdiv. apply Rmult_lt_0_compat;
      [exact HA1 | apply Rinv_0_lt_compat; exact HA2]. }
  assert (HBpos : (0 < (1 - f) / (1 - fs))%R).
  { unfold Rdiv. apply Rmult_lt_0_compat;
      [exact HB1 | apply Rinv_0_lt_compat; exact HB2]. }
  assert (HlnA : (ln ((1 + b * f) / (1 + b * fs))
                   = ln (1 + b * f) - ln (1 + b * fs))%R).
  { unfold Rdiv. rewrite ln_mult
      by (try exact HA1; apply Rinv_0_lt_compat; exact HA2).
    rewrite ln_Rinv by exact HA2. ring. }
  assert (HlnB : (ln ((1 - f) / (1 - fs))
                   = ln (1 - f) - ln (1 - fs))%R).
  { unfold Rdiv. rewrite ln_mult
      by (try exact HB1; apply Rinv_0_lt_compat; exact HB2).
    rewrite ln_Rinv by exact HB2. ring. }
  assert (Hle1 : (p * ln ((1 + b * f) / (1 + b * fs))
                  <= p * ((1 + b * f) / (1 + b * fs) - 1))%R).
  { apply Rmult_le_compat_l; [lra | apply ln_le; exact HApos]. }
  assert (Hle2 : (q * ln ((1 - f) / (1 - fs))
                  <= q * ((1 - f) / (1 - fs) - 1))%R).
  { apply Rmult_le_compat_l; [lra | apply ln_le; exact HBpos]. }
  assert (Hzero : (p * ((1 + b * f) / (1 + b * fs) - 1)
                   + q * ((1 - f) / (1 - fs) - 1) = 0)%R).
  { assert (E1 : (p * ((1 + b * f) / (1 + b * fs) - 1)
                  = (f - fs) * (b * p / (1 + b * fs)))%R)
      by (field; repeat split; lra).
    assert (E2 : (q * ((1 - f) / (1 - fs) - 1)
                  = (fs - f) * (q / (1 - fs)))%R)
      by (field; repeat split; lra).
    rewrite E1, E2, Hfoc. ring. }
  unfold kelly_objective.
  rewrite HlnA in Hle1. rewrite HlnB in Hle2.
  lra.
Qed.

(* Boundary case: when f* <= 0 (edge b*p - q <= 0), the optimum over
   [0,1) is at f = 0. *)
Theorem kelly_boundary_zero :
  forall (b p q f : R),
    (0 < b)%R -> (0 <= p)%R -> (p <= 1)%R -> (q = 1 - p)%R ->
    (b * p - q <= 0)%R -> (0 <= f)%R -> (f < 1)%R ->
    (kelly_objective b p q f <= kelly_objective b p q 0)%R.
Proof.
  intros b p q f Hb Hp Hp1 Hq Hle Hf0 Hf1.
  assert (Hq0 : (0 <= q)%R) by (rewrite Hq; lra).
  assert (HA : (0 < 1 + b * f)%R)
    by (assert (0 <= b * f)%R by (apply Rmult_le_pos; lra); lra).
  assert (HB : (0 < 1 - f)%R) by lra.
  assert (H0 : (kelly_objective b p q 0 = 0)%R).
  { unfold kelly_objective.
    replace ((1 + b * 0)%R) with (1)%R by ring.
    replace ((1 - 0)%R) with (1)%R by ring.
    rewrite ln_1. ring. }
  rewrite H0.
  unfold kelly_objective.
  assert (H1 : (p * ln (1 + b * f) <= p * (b * f))%R).
  { apply Rmult_le_compat_l; [exact Hp |].
    assert (Hle1 := ln_le (1 + b * f) HA). lra. }
  assert (H2 : (q * ln (1 - f) <= q * (- f))%R).
  { apply Rmult_le_compat_l; [exact Hq0 |].
    assert (Hle2 := ln_le (1 - f) HB). lra. }
  assert (H3 : (p * (b * f) + q * (- f) <= 0)%R).
  { assert (E : (p * (b * f) + q * (- f) = f * (b * p - q))%R) by ring.
    rewrite E.
    replace ((f * (b * p - q))%R) with (- (f * (q - b * p)))%R by ring.
    assert (Hpos : (0 <= f * (q - b * p))%R).
    { apply Rmult_le_pos; [exact Hf0 | lra]. }
    lra. }
  lra.
Qed.

(* Boundary case: when f* >= 1 (edge b*p - q >= b), g is increasing
   on [0,1), so no interior maximum exists — the supremum is approached
   as f -> 1. *)
Theorem kelly_boundary_one_increasing :
  forall (b p q f1 f2 : R),
    (0 < b)%R -> (0 < p)%R -> (p < 1)%R -> (q = 1 - p)%R ->
    (b <= b * p - q)%R ->
    (0 <= f1)%R -> (f1 <= f2)%R -> (f2 < 1)%R ->
    (kelly_objective b p q f1 <= kelly_objective b p q f2)%R.
Proof.
  intros b p q f1 f2 Hb Hp Hp1 Hq Hge Hf10 Hf12 Hf21.
  assert (Hq0 : (0 < q)%R) by (rewrite Hq; lra).
  assert (HA1 : (0 < 1 + b * f1)%R)
    by (assert (0 <= b * f1)%R by (apply Rmult_le_pos; lra); lra).
  assert (HA2 : (0 < 1 + b * f2)%R)
    by (assert (0 <= b * f2)%R by (apply Rmult_le_pos; lra); lra).
  assert (HB1 : (0 < 1 - f1)%R) by lra.
  assert (HB2 : (0 < 1 - f2)%R) by lra.
  assert (HApos : (0 < (1 + b * f2) / (1 + b * f1))%R).
  { unfold Rdiv. apply Rmult_lt_0_compat;
      [exact HA2 | apply Rinv_0_lt_compat; exact HA1]. }
  assert (HBpos : (0 < (1 - f2) / (1 - f1))%R).
  { unfold Rdiv. apply Rmult_lt_0_compat;
      [exact HB2 | apply Rinv_0_lt_compat; exact HB1]. }
  assert (HlnA : (ln ((1 + b * f2) / (1 + b * f1))
                   = ln (1 + b * f2) - ln (1 + b * f1))%R).
  { unfold Rdiv. rewrite ln_mult
      by (try exact HA2; apply Rinv_0_lt_compat; exact HA1).
    rewrite ln_Rinv by exact HA1. ring. }
  assert (HlnB : (ln ((1 - f2) / (1 - f1))
                   = ln (1 - f2) - ln (1 - f1))%R).
  { unfold Rdiv. rewrite ln_mult
      by (try exact HB2; apply Rinv_0_lt_compat; exact HB1).
    rewrite ln_Rinv by exact HB1. ring. }
  assert (Hge1 : (p * (1 - / ((1 + b * f2) / (1 + b * f1)))
                  <= p * ln ((1 + b * f2) / (1 + b * f1)))%R).
  { apply Rmult_le_compat_l; [lra | apply ln_ge; exact HApos]. }
  assert (Hge2 : (q * (1 - / ((1 - f2) / (1 - f1)))
                  <= q * ln ((1 - f2) / (1 - f1)))%R).
  { apply Rmult_le_compat_l; [lra | apply ln_ge; exact HBpos]. }
  assert (Hsum : (p * (1 - / ((1 + b * f2) / (1 + b * f1)))
                  + q * (1 - / ((1 - f2) / (1 - f1)))
                  = (f2 - f1) * (b * p / (1 + b * f2) - q / (1 - f2)))%R)
    by (field; repeat split; lra).
  assert (Hbr : (0 <= b * p / (1 + b * f2) - q / (1 - f2))%R).
  { assert (E : ((b * p / (1 + b * f2) - q / (1 - f2))%R
                 = ((b * p - q) - b * f2)
                   / ((1 + b * f2) * (1 - f2)))%R)
      by (rewrite Hq; field; repeat split; lra).
    rewrite E.
    assert (Hbf : (b * f2 < b)%R).
    { assert (Hlt : (b * f2 < b * 1)%R)
        by (apply Rmult_lt_compat_l; [exact Hb | exact Hf21]).
      rewrite Rmult_1_r in Hlt. exact Hlt. }
    assert (Hnum : (0 <= (b * p - q) - b * f2)%R) by lra.
    assert (Hden : (0 < (1 + b * f2) * (1 - f2))%R)
      by (apply Rmult_lt_0_compat; assumption).
    unfold Rdiv. apply Rmult_le_pos; [exact Hnum |].
    apply Rlt_le. apply Rinv_0_lt_compat. exact Hden. }
  assert (Hprod : (0 <= (f2 - f1)
                        * (b * p / (1 + b * f2) - q / (1 - f2)))%R).
  { apply Rmult_le_pos; [lra | exact Hbr]. }
  unfold kelly_objective.
  rewrite HlnA in Hge1. rewrite HlnB in Hge2.
  lra.
Qed.

(* Concrete R example (supporting evidence): b = 1, p = 3/4, q = 1/4,
   f* = 1/2, and g(1/2) > g(0) = 0.  The strict inequality ln 2 <
   3 * ln (3/2) is proved from 2 < (3/2)^3 and monotonicity of ln. *)
Example kelly_beats_zero :
  (kelly_objective 1 (3 / 4) (1 / 4) 0
   < kelly_objective 1 (3 / 4) (1 / 4) (1 / 2))%R.
Proof.
  unfold kelly_objective.
  assert (HL : ((3 / 4) * ln (1 + 1 * 0) + (1 / 4) * ln (1 - 0) = 0)%R).
  { replace ((1 + 1 * 0)%R) with (1)%R by ring.
    replace ((1 - 0)%R) with (1)%R by ring.
    rewrite ln_1. ring. }
  rewrite HL.
  replace ((1 + 1 * (1 / 2))%R) with (3 / 2)%R by field.
  replace ((1 - 1 / 2)%R) with (1 / 2)%R by field.
  assert (Hhalf : (ln (1 / 2) = - ln 2)%R).
  { replace ((1 / 2)%R) with (/ 2)%R by field. apply ln_Rinv. lra. }
  rewrite Hhalf.
  assert (Hpow : (ln 2 < 3 * ln (3 / 2))%R).
  { assert (H20 : (0 < 2)%R) by lra.
    assert (Hlt : (2 < (3 / 2) * ((3 / 2) * (3 / 2)))%R) by lra.
    assert (H32 : (0 < 3 / 2)%R) by lra.
    assert (Hln := ln_increasing 2 ((3 / 2) * ((3 / 2) * (3 / 2)))
                                  H20 Hlt).
    assert (Hex : (ln ((3 / 2) * ((3 / 2) * (3 / 2)))
                   = 3 * ln (3 / 2))%R).
    { rewrite ln_mult by lra. rewrite ln_mult by lra. ring. }
    rewrite Hex in Hln. exact Hln. }
  lra.
Qed.

(* NEGATIVE test (Fail): g(0) is not g(1/2) in the example above. *)
Fail Check (eq_refl :
  (kelly_objective 1 (3 / 4) (1 / 4) 0
   = kelly_objective 1 (3 / 4) (1 / 4) (1 / 2))%R).

(* ------------------------------------------------------------------ *)
(* Print Assumptions.                                                  *)
(* ------------------------------------------------------------------ *)

Print Assumptions kelly_fraction_nonpos.
Print Assumptions kelly_fraction_ge_one.
Print Assumptions kelly_marginal_zero.
Print Assumptions kelly_marginal_sign_left.
Print Assumptions kelly_marginal_sign_right.
Print Assumptions kelly_fraction_outside_not_optimal.
Print Assumptions ln_le.
Print Assumptions ln_ge.
Print Assumptions ln_support.
Print Assumptions ln_concave.
Print Assumptions kelly_objective_concave.
Print Assumptions kelly_optimal_interior.
Print Assumptions kelly_boundary_zero.
Print Assumptions kelly_boundary_one_increasing.
Print Assumptions kelly_beats_zero.

(* Print Assumptions for the remaining theorems/lemmas. *)
Print Assumptions Qdiv_neq_0.
Print Assumptions Qdiv_sub_common.
Print Assumptions Qlt_0_1.
Print Assumptions kelly_fraction_neg_example.
