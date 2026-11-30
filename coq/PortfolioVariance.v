(* PortfolioVariance.v — covariance expansion and portfolio variance
   over exact Q (SF-013). *)
(* Assets are functions X i s (asset i, state s) over a finite list
   of states ss; expectation is the uniform finite mean. Covariance
   is defined from first principles, Cov(X_i, X_j)
   = E[X_i X_j] - E[X_i] E[X_j], and the main theorem proves
   Var(SUM_i w_i X_i) = SUM_i SUM_j w_i w_j Cov(X_i, X_j) by
   expanding the square, interchanging the finite sums, and
   collecting terms -- not by defining one side to be the other.
   The file also proves the bilinear expansion (variance of a sum
   of two portfolios) and the scaling law. *)
(* SPDX-License-Identifier: AGPL-3.0-only *)
(* Copyright (C) 2026 AHMADALIPARR *)

From Coq Require Import QArith Qring Qround Qpower List.
Import ListNotations.
From Coq Require Import Lia.
From SovereignFinance Require Import DoubleEntry.
Open Scope Q_scope.

(* ---------- finite sums ---------- *)

Definition fsum (f : nat -> Q) (is : list nat) : Q :=
  qsum (map f is).

Lemma fsum_cons : forall (f : nat -> Q) (i : nat) (is : list nat),
  (fsum f (i :: is) == f i + fsum f is)%Q.
Proof. intros f i is. unfold fsum. simpl. ring. Qed.

Lemma fsum_app : forall (f : nat -> Q) (is js : list nat),
  (fsum f (is ++ js) == fsum f is + fsum f js)%Q.
Proof.
  intros f is js. unfold fsum. rewrite map_app, qsum_app. reflexivity.
Qed.

Lemma fsum_ext : forall (f g : nat -> Q) (is : list nat),
  (forall i, In i is -> (f i == g i)%Q) ->
  (fsum f is == fsum g is)%Q.
Proof.
  intros f g is. induction is as [|i is IH]; intros H.
  - reflexivity.
  - rewrite (fsum_cons f i is). rewrite (fsum_cons g i is).
    rewrite (H i (or_introl eq_refl)).
    rewrite (IH (fun x Hx => H x (or_intror Hx))). ring.
Qed.

Lemma fsum_add : forall (f g : nat -> Q) (is : list nat),
  (fsum (fun i => f i + g i) is == fsum f is + fsum g is)%Q.
Proof.
  intros f g is. induction is as [|i is IH].
  - reflexivity.
  - rewrite (fsum_cons (fun i => f i + g i) i is).
    rewrite (fsum_cons f i is). rewrite (fsum_cons g i is).
    rewrite IH. ring.
Qed.

Lemma fsum_sub : forall (f g : nat -> Q) (is : list nat),
  (fsum (fun i => f i - g i) is == fsum f is - fsum g is)%Q.
Proof.
  intros f g is. induction is as [|i is IH].
  - reflexivity.
  - rewrite (fsum_cons (fun i => f i - g i) i is).
    rewrite (fsum_cons f i is). rewrite (fsum_cons g i is).
    rewrite IH. ring.
Qed.

Lemma fsum_scale : forall (c : Q) (f : nat -> Q) (is : list nat),
  (fsum (fun i => c * f i) is == c * fsum f is)%Q.
Proof.
  intros c f is. induction is as [|i is IH].
  - unfold fsum. simpl. ring.
  - rewrite (fsum_cons (fun i => c * f i) i is).
    rewrite (fsum_cons f i is). rewrite IH. ring.
Qed.

Lemma fsum_scale_r : forall (c : Q) (f : nat -> Q) (is : list nat),
  (fsum (fun i => f i * c) is == fsum f is * c)%Q.
Proof.
  intros c f is. induction is as [|i is IH].
  - unfold fsum. simpl. ring.
  - rewrite (fsum_cons (fun i => f i * c) i is).
    rewrite (fsum_cons f i is). rewrite IH. ring.
Qed.

Lemma fsum_zero : forall (is : list nat),
  (fsum (fun _ => 0) is == 0)%Q.
Proof.
  intros is. induction is as [|i is IH].
  - reflexivity.
  - rewrite (fsum_cons (fun _ => 0) i is). rewrite IH. ring.
Qed.

Lemma fsum_div : forall (c : Q) (f : nat -> Q) (is : list nat),
  ~ (c == 0)%Q ->
  (fsum f is / c == fsum (fun i => f i / c) is)%Q.
Proof.
  intros c f is Hc. unfold Qdiv.
  rewrite (Qmult_comm (fsum f is) (/ c)).
  rewrite <- (fsum_scale (/ c) f is).
  apply fsum_ext. intros i _. ring.
Qed.

(* ---------- double sums ---------- *)

Definition dsum (f : nat -> nat -> Q) (is js : list nat) : Q :=
  fsum (fun i => fsum (fun j => f i j) js) is.

Lemma dsum_cons_l : forall (f : nat -> nat -> Q)
  (i : nat) (is js : list nat),
  (dsum f (i :: is) js
   == fsum (fun j => f i j) js + dsum f is js)%Q.
Proof. intros f i is js. apply fsum_cons. Qed.

Lemma dsum_nil_l : forall (f : nat -> nat -> Q) (js : list nat),
  (dsum f [] js == 0)%Q.
Proof. intros f js. reflexivity. Qed.

Lemma dsum_nil_r : forall (f : nat -> nat -> Q) (is : list nat),
  (dsum f is [] == 0)%Q.
Proof.
  intros f is. unfold dsum.
  assert (Heq : (fsum (fun i => fsum (fun j => f i j) []) is
                  == fsum (fun _ => 0) is)%Q).
  { apply fsum_ext. intros i _. reflexivity. }
  rewrite Heq. apply fsum_zero.
Qed.

Lemma dsum_zero : forall (is js : list nat),
  (dsum (fun _ _ => 0) is js == 0)%Q.
Proof.
  intros is js. induction is as [|i is IH].
  - reflexivity.
  - rewrite dsum_cons_l. rewrite fsum_zero. rewrite IH. ring.
Qed.

Lemma dsum_add : forall (f g : nat -> nat -> Q) (is js : list nat),
  (dsum (fun i j => f i j + g i j) is js
   == dsum f is js + dsum g is js)%Q.
Proof.
  intros f g is js. induction is as [|i is IH].
  - reflexivity.
  - rewrite dsum_cons_l. rewrite dsum_cons_l. rewrite dsum_cons_l.
    rewrite fsum_add. rewrite IH.
    change (fsum (f i) js) with (fsum (fun j => f i j) js).
    change (fsum (g i) js) with (fsum (fun j => g i j) js).
    ring.
Qed.

Lemma dsum_sub : forall (f g : nat -> nat -> Q) (is js : list nat),
  (dsum (fun i j => f i j - g i j) is js
   == dsum f is js - dsum g is js)%Q.
Proof.
  intros f g is js. induction is as [|i is IH].
  - reflexivity.
  - rewrite dsum_cons_l. rewrite dsum_cons_l. rewrite dsum_cons_l.
    rewrite fsum_sub. rewrite IH.
    change (fsum (f i) js) with (fsum (fun j => f i j) js).
    change (fsum (g i) js) with (fsum (fun j => g i j) js).
    ring.
Qed.

Lemma dsum_ext : forall (f g : nat -> nat -> Q) (is js : list nat),
  (forall i j, In i is -> In j js -> (f i j == g i j)%Q) ->
  (dsum f is js == dsum g is js)%Q.
Proof.
  intros f g is js H. unfold dsum.
  apply fsum_ext. intros i Hi.
  apply fsum_ext. intros j Hj. apply H; assumption.
Qed.

Lemma dsum_scale : forall (c : Q) (f : nat -> nat -> Q)
  (is js : list nat),
  (dsum (fun i j => c * f i j) is js == c * dsum f is js)%Q.
Proof.
  intros c f is js. induction is as [|i is IH].
  - rewrite dsum_nil_l. rewrite dsum_nil_l.
    assert (E : ((c * 0)%Q == 0)%Q) by ring.
    rewrite E. reflexivity.
  - rewrite dsum_cons_l. rewrite dsum_cons_l.
    rewrite fsum_scale. rewrite IH.
    change (fsum (f i) js) with (fsum (fun j => f i j) js).
    ring.
Qed.

Lemma dsum_app_r : forall (f : nat -> nat -> Q)
  (is : list nat) (j : nat) (js : list nat),
  (dsum f is (j :: js)
   == dsum f is js + fsum (fun i => f i j) is)%Q.
Proof.
  intros f is j js. induction is as [|i is IH].
  - reflexivity.
  - rewrite dsum_cons_l. rewrite dsum_cons_l.
    rewrite (fsum_cons (fun j' => f i j') j js).
    rewrite IH.
    rewrite (fsum_cons (fun i' => f i' j) i is).
    ring.
Qed.

Lemma dsum_swap : forall (f : nat -> nat -> Q) (is js : list nat),
  (dsum f is js == dsum (fun j i => f i j) js is)%Q.
Proof.
  intros f is js. induction is as [|i is IH].
  - rewrite dsum_nil_l. rewrite dsum_nil_r. reflexivity.
  - rewrite dsum_cons_l. rewrite IH. rewrite dsum_app_r. ring.
Qed.

Lemma dsum_div : forall (c : Q) (f : nat -> nat -> Q)
  (is js : list nat),
  ~ (c == 0)%Q ->
  (dsum f is js / c == dsum (fun i j => f i j / c) is js)%Q.
Proof.
  intros c f is js Hc. unfold Qdiv.
  rewrite (Qmult_comm (dsum f is js) (/ c)).
  rewrite <- (dsum_scale (/ c) f is js).
  apply dsum_ext. intros i j _ _. ring.
Qed.

(* Square of a sum is a double sum. *)
Lemma sum_mul_dsum : forall (f g : nat -> Q) (is : list nat),
  (fsum f is * fsum g is
   == dsum (fun i j => f i * g j) is is)%Q.
Proof.
  intros f g is. induction is as [|i is IH].
  - reflexivity.
  - rewrite (fsum_cons f i is). rewrite (fsum_cons g i is).
    rewrite dsum_cons_l.
    rewrite (fsum_cons (fun j => f i * g j) i is).
    rewrite dsum_app_r.
    rewrite fsum_scale.
    rewrite (fsum_scale_r (g i) f is).
    rewrite <- IH. ring.
Qed.

(* ---------- sum interchange ---------- *)

Lemma qsum_map_ext : forall (f g : nat -> Q) (xs : list nat),
  (forall x, In x xs -> (f x == g x)%Q) ->
  (qsum (map f xs) == qsum (map g xs))%Q.
Proof.
  intros f g xs. induction xs as [|x xs IH]; intros H.
  - reflexivity.
  - change (map f (x :: xs)) with (f x :: map f xs).
    change (map g (x :: xs)) with (g x :: map g xs).
    change (qsum (f x :: map f xs))
      with (f x + qsum (map f xs)).
    change (qsum (g x :: map g xs))
      with (g x + qsum (map g xs)).
    rewrite (H x (or_introl eq_refl)).
    rewrite (IH (fun y Hy => H y (or_intror Hy))). ring.
Qed.

Lemma qsum_fsum_swap : forall (g : nat -> nat -> Q)
  (is ss : list nat),
  (qsum (map (fun s => fsum (fun i => g i s) is) ss)
   == fsum (fun i => qsum (map (fun s => g i s) ss)) is)%Q.
Proof.
  intros g is ss. induction is as [|i is IH].
  - assert (Hz : (qsum (map (fun s => fsum (fun i0 => g i0 s) []) ss)
                   == 0)%Q).
    { change (qsum (map (fun s => fsum (fun i0 => g i0 s) []) ss))
        with (fsum (fun s => fsum (fun i0 => g i0 s) []) ss).
      rewrite (fsum_ext (fun s => fsum (fun i0 => g i0 s) [])
                        (fun _ => 0) ss).
      - apply fsum_zero.
      - intros s _. reflexivity. }
    rewrite Hz. reflexivity.
  - assert (Hstep : (qsum (map (fun s => fsum (fun i0 => g i0 s)
                                              (i :: is)) ss)
                     == qsum (map (fun s => g i s) ss)
                        + qsum (map (fun s => fsum (fun i0 => g i0 s)
                                                  is) ss))%Q).
    { assert (Hpt : (forall s, In s ss ->
                    (fsum (fun i0 => g i0 s) (i :: is)
                     == g i s + fsum (fun i0 => g i0 s) is)%Q)).
      { intros s _. apply (fsum_cons (fun i0 => g i0 s) i is). }
      rewrite (qsum_map_ext _ _ _ Hpt).
      change (qsum (map (fun s => g i s
                                  + fsum (fun i0 => g i0 s) is) ss))
        with (fsum (fun s => g i s
                             + fsum (fun i0 => g i0 s) is) ss).
      change (qsum (map (fun s => g i s) ss))
        with (fsum (fun s => g i s) ss).
      change (qsum (map (fun s => fsum (fun i0 => g i0 s) is) ss))
        with (fsum (fun s => fsum (fun i0 => g i0 s) is) ss).
      apply fsum_add. }
    rewrite Hstep. rewrite IH.
    rewrite (fsum_cons (fun i0 => qsum (map (fun s => g i0 s) ss))
                       i is).
    ring.
Qed.

Lemma qsum_dsum_swap : forall (g : nat -> nat -> nat -> Q)
  (is js ss : list nat),
  (qsum (map (fun s => dsum (fun i j => g i j s) is js) ss)
   == dsum (fun i j => qsum (map (fun s => g i j s) ss)) is js)%Q.
Proof.
  intros g is js ss. induction ss as [|s ss IH].
  - simpl. symmetry. apply dsum_zero.
  - change (map (fun s => dsum (fun i j => g i j s) is js) (s :: ss))
      with (dsum (fun i j => g i j s) is js
            :: map (fun s => dsum (fun i j => g i j s) is js) ss).
    change (qsum (dsum (fun i j => g i j s) is js
                  :: map (fun s => dsum (fun i j => g i j s) is js) ss))
      with (dsum (fun i j => g i j s) is js
            + qsum (map (fun s => dsum (fun i j => g i j s) is js) ss)).
    rewrite IH.
    assert (Hstep : (dsum (fun i j => qsum (map (fun s => g i j s)
                                                (s :: ss))) is js
                     == dsum (fun i j => g i j s
                                        + qsum (map (fun s => g i j s)
                                                    ss)) is js)%Q).
    { apply dsum_ext. intros i0 j0 _ _.
      change (map (fun s => g i0 j0 s) (s :: ss))
        with (g i0 j0 s :: map (fun s => g i0 j0 s) ss).
      change (qsum (g i0 j0 s :: map (fun s => g i0 j0 s) ss))
        with (g i0 j0 s + qsum (map (fun s => g i0 j0 s) ss)).
      ring. }
    rewrite Hstep. rewrite dsum_add. ring.
Qed.

(* ---------- uniform finite mean ---------- *)

Definition nq (ss : list nat) : Q := (Z.of_nat (length ss) # 1)%Q.

Lemma nq_neq_0 : forall ss, (length ss <> 0)%nat ->
  ~ (nq ss == 0)%Q.
Proof.
  intros ss Hlen Heq.
  destruct (length ss) as [|m] eqn:E.
  - contradiction.
  - unfold nq in Heq. rewrite E in Heq.
    unfold Qeq in Heq. simpl in Heq. discriminate Heq.
Qed.

Definition mean (f : nat -> Q) (ss : list nat) : Q :=
  qsum (map f ss) / nq ss.

Lemma mean_ext : forall (f g : nat -> Q) (ss : list nat),
  (forall s, In s ss -> (f s == g s)%Q) ->
  (mean f ss == mean g ss)%Q.
Proof.
  intros f g ss H. unfold mean.
  rewrite (qsum_map_ext f g ss H). reflexivity.
Qed.

Lemma mean_add : forall (f g : nat -> Q) (ss : list nat),
  ~ (nq ss == 0)%Q ->
  (mean (fun s => f s + g s) ss == mean f ss + mean g ss)%Q.
Proof.
  intros f g ss Hne. unfold mean.
  assert (Hsum : (qsum (map (fun s => f s + g s) ss)
                  == qsum (map f ss) + qsum (map g ss))%Q).
  { change (qsum (map (fun s => f s + g s) ss))
      with (fsum (fun s => f s + g s) ss).
    change (qsum (map f ss)) with (fsum f ss).
    change (qsum (map g ss)) with (fsum g ss).
    apply fsum_add. }
  rewrite Hsum. field. exact Hne.
Qed.

Lemma mean_scale : forall (c : Q) (f : nat -> Q) (ss : list nat),
  ~ (nq ss == 0)%Q ->
  (mean (fun s => c * f s) ss == c * mean f ss)%Q.
Proof.
  intros c f ss Hne. unfold mean.
  assert (Hsc : (qsum (map (fun s => c * f s) ss)
                  == c * qsum (map f ss))%Q).
  { change (qsum (map (fun s => c * f s) ss))
      with (fsum (fun s => c * f s) ss).
    change (qsum (map f ss)) with (fsum f ss).
    apply fsum_scale. }
  rewrite Hsc. field. exact Hne.
Qed.

Lemma mean_fsum : forall (g : nat -> nat -> Q) (is ss : list nat),
  ~ (nq ss == 0)%Q ->
  (mean (fun s => fsum (fun i => g i s) is) ss
   == fsum (fun i => mean (fun s => g i s) ss) is)%Q.
Proof.
  intros g is ss Hne. unfold mean.
  rewrite qsum_fsum_swap.
  rewrite (fsum_div (nq ss)
                    (fun i => qsum (map (fun s => g i s) ss)) is Hne).
  apply fsum_ext. intros i _. reflexivity.
Qed.

Lemma mean_dsum : forall (g : nat -> nat -> nat -> Q)
  (is js ss : list nat),
  ~ (nq ss == 0)%Q ->
  (mean (fun s => dsum (fun i j => g i j s) is js) ss
   == dsum (fun i j => mean (fun s => g i j s) ss) is js)%Q.
Proof.
  intros g is js ss Hne. unfold mean.
  rewrite qsum_dsum_swap.
  rewrite (dsum_div (nq ss)
                    (fun i j => qsum (map (fun s => g i j s) ss))
                    is js Hne).
  apply dsum_ext. intros i j _ _. reflexivity.
Qed.

(* ---------- portfolio variance ---------- *)

Definition port_val (w : nat -> Q) (X : nat -> nat -> Q)
  (s : nat) (is : list nat) : Q :=
  fsum (fun i => w i * X i s) is.

Definition port_var (w : nat -> Q) (X : nat -> nat -> Q)
  (is ss : list nat) : Q :=
  mean (fun s => port_val w X s is * port_val w X s is) ss
  - mean (fun s => port_val w X s is) ss
    * mean (fun s => port_val w X s is) ss.

Definition cov (X : nat -> nat -> Q) (i j : nat) (ss : list nat) : Q :=
  mean (fun s => X i s * X j s) ss
  - mean (X i) ss * mean (X j) ss.

(* The portfolio variance formula: variance of the weighted sum is
   the double sum of weights times covariances. *)
Theorem portfolio_variance_formula :
  forall (w : nat -> Q) (X : nat -> nat -> Q) (is ss : list nat),
    (length ss <> 0)%nat ->
    (port_var w X is ss
     == dsum (fun i j => w i * w j * cov X i j ss) is is)%Q.
Proof.
  intros w X is ss Hlen.
  assert (Hne : ~ (nq ss == 0)%Q) by (apply nq_neq_0; exact Hlen).
  unfold port_var, cov.
  assert (Hsq : (mean (fun s => port_val w X s is
                               * port_val w X s is) ss
                  == dsum (fun i j => w i * w j
                             * mean (fun s => X i s * X j s) ss)
                         is is)%Q).
  { unfold port_val.
    rewrite (mean_ext
               (fun s => fsum (fun i => w i * X i s) is
                         * fsum (fun i => w i * X i s) is)
               (fun s => dsum (fun i j => (w i * X i s)
                                          * (w j * X j s)) is is)
               ss).
    2: { intros s _. apply sum_mul_dsum. }
    rewrite mean_dsum by exact Hne.
    apply dsum_ext. intros i j _ _.
    assert (Hsc : (mean (fun s => (w i * X i s) * (w j * X j s)) ss
                   == (w i * w j)
                      * mean (fun s => X i s * X j s) ss)%Q).
    { assert (Hpt : forall s,
                 ((w i * X i s) * (w j * X j s)
                  == (w i * w j) * (X i s * X j s))%Q).
      { intro s. ring. }
      rewrite (mean_ext _ _ _ (fun s _ => Hpt s)).
      apply mean_scale. exact Hne. }
    exact Hsc. }
  assert (Hmean : (mean (fun s => port_val w X s is) ss
                   == fsum (fun i => w i * mean (X i) ss) is)%Q).
  { unfold port_val.
    rewrite (mean_fsum (fun i s => w i * X i s) is ss Hne).
    apply fsum_ext. intros i _.
    apply mean_scale. exact Hne. }
  assert (Hmean2 : (mean (fun s => port_val w X s is) ss
                    * mean (fun s => port_val w X s is) ss
                    == dsum (fun i j => (w i * mean (X i) ss)
                                        * (w j * mean (X j) ss))
                           is is)%Q).
  { rewrite Hmean. apply sum_mul_dsum. }
  rewrite Hsq, Hmean2.
  rewrite <- (dsum_sub
                (fun i j => w i * w j
                            * mean (fun s => X i s * X j s) ss)
                (fun i j => (w i * mean (X i) ss)
                            * (w j * mean (X j) ss)) is is).
  apply dsum_ext. intros i j _ _. ring.
Qed.

Theorem cov_symmetric :
  forall (X : nat -> nat -> Q) (i j : nat) (ss : list nat),
    (cov X i j ss == cov X j i ss)%Q.
Proof.
  intros X i j ss. unfold cov.
  assert (Hswap : (mean (fun s => X i s * X j s) ss
                   == mean (fun s => X j s * X i s) ss)%Q).
  { apply mean_ext. intros s _. ring. }
  rewrite Hswap. ring.
Qed.

(* Covariance bilinear expansion, left argument. *)
Theorem cov_bilinear_add_left :
  forall (u v w : nat -> Q) (C : nat -> nat -> Q)
    (is js : list nat),
    (dsum (fun i j => (u i + v i) * w j * C i j) is js
     == dsum (fun i j => u i * w j * C i j) is js
        + dsum (fun i j => v i * w j * C i j) is js)%Q.
Proof.
  intros u v w C is js.
  assert (Hpt : (dsum (fun i j => (u i + v i) * w j * C i j) is js
                 == dsum (fun i j => u i * w j * C i j
                                    + v i * w j * C i j) is js)%Q).
  { apply dsum_ext. intros i j _ _. ring. }
  rewrite Hpt. apply dsum_add.
Qed.

(* Covariance bilinear expansion, right argument. *)
Theorem cov_bilinear_add_right :
  forall (u v w : nat -> Q) (C : nat -> nat -> Q)
    (is js : list nat),
    (dsum (fun i j => u i * (v j + w j) * C i j) is js
     == dsum (fun i j => u i * v j * C i j) is js
        + dsum (fun i j => u i * w j * C i j) is js)%Q.
Proof.
  intros u v w C is js.
  assert (Hpt : (dsum (fun i j => u i * (v j + w j) * C i j) is js
                 == dsum (fun i j => u i * v j * C i j
                                    + u i * w j * C i j) is js)%Q).
  { apply dsum_ext. intros i j _ _. ring. }
  rewrite Hpt. apply dsum_add.
Qed.

(* Variance of a sum of two portfolios: the cross term appears. *)
Theorem port_var_add :
  forall (u v : nat -> Q) (X : nat -> nat -> Q) (is ss : list nat),
    (length ss <> 0)%nat ->
    (port_var (fun i => u i + v i) X is ss
     == port_var u X is ss
        + 2 * dsum (fun i j => u i * v j * cov X i j ss) is is
        + port_var v X is ss)%Q.
Proof.
  intros u v X is ss Hlen.
  rewrite (portfolio_variance_formula (fun i => u i + v i) X is ss Hlen).
  rewrite (portfolio_variance_formula u X is ss Hlen).
  rewrite (portfolio_variance_formula v X is ss Hlen).
  assert (Hexpand : (dsum (fun i j => (u i + v i) * (u j + v j)
                                       * cov X i j ss) is is
                     == dsum (fun i j => u i * u j * cov X i j ss) is is
                        + dsum (fun i j => u i * v j * cov X i j ss) is is
                        + dsum (fun i j => v i * u j * cov X i j ss) is is
                        + dsum (fun i j => v i * v j * cov X i j ss) is is)%Q).
  { assert (Hpt : (dsum (fun i j => (u i + v i) * (u j + v j)
                                     * cov X i j ss) is is
                   == dsum (fun i j => u i * u j * cov X i j ss
                                      + u i * v j * cov X i j ss
                                      + v i * u j * cov X i j ss
                                      + v i * v j * cov X i j ss) is is)%Q).
    { apply dsum_ext. intros i j _ _. ring. }
    rewrite Hpt.
    rewrite dsum_add. rewrite dsum_add. rewrite dsum_add.
    ring. }
  assert (Hcross : (dsum (fun i j => v i * u j * cov X i j ss) is is
                    == dsum (fun i j => u i * v j * cov X i j ss) is is)%Q).
  { rewrite (dsum_swap (fun i j => v i * u j * cov X i j ss) is is).
    apply dsum_ext. intros i j _ _.
    rewrite (cov_symmetric X j i ss). ring. }
  rewrite Hexpand. rewrite Hcross. ring.
Qed.

(* Scaling law: scaling all weights by c scales the variance by c^2. *)
Theorem port_var_scale :
  forall (c : Q) (w : nat -> Q) (X : nat -> nat -> Q)
    (is ss : list nat),
    (length ss <> 0)%nat ->
    (port_var (fun i => c * w i) X is ss
     == c * c * port_var w X is ss)%Q.
Proof.
  intros c w X is ss Hlen.
  rewrite (portfolio_variance_formula (fun i => c * w i) X is ss Hlen).
  rewrite (portfolio_variance_formula w X is ss Hlen).
  assert (Hext : (dsum (fun i j => (c * w i) * (c * w j)
                                     * cov X i j ss) is is
                  == dsum (fun i j => c * (c * (w i * w j
                                                * cov X i j ss)))
                         is is)%Q).
  { apply dsum_ext. intros i j _ _. ring. }
  rewrite Hext. rewrite dsum_scale. rewrite dsum_scale. ring.
Qed.

(* Concrete example: two identical assets X i s = s over states
   {0, 1}, unit weights. Portfolio values 0 and 2, mean 1,
   variance 1; every covariance is 1/4, and the formula gives
   4 * (1/4) = 1. *)
Example portfolio_variance_example :
  (port_var (fun _ => 1) (fun _ s => (Z.of_nat s # 1))
            ([0; 1]%nat) ([0; 1]%nat)
   == 1)%Q.
Proof. vm_compute. reflexivity. Qed.

(* NEGATIVE regression test: dropping the cross terms is false.
   With the example above, the diagonal-only sum is 1/4 + 1/4 = 1/2,
   but the true variance is 1; the missing 1/2 is the cross terms. *)
Theorem port_var_cross_terms_matter :
  ~ (port_var (fun _ => 1) (fun _ s => (Z.of_nat s # 1))
              ([0; 1]%nat) ([0; 1]%nat)
     == (1 * 1 * cov (fun _ s => (Z.of_nat s # 1)) 0 0 ([0; 1]%nat)
         + 1 * 1 * cov (fun _ s => (Z.of_nat s # 1)) 1 1 ([0; 1]%nat)))%Q.
Proof.
  intro H. vm_compute in H. unfold Qeq in H. simpl in H. discriminate.
Qed.

Print Assumptions portfolio_variance_formula.
Print Assumptions cov_symmetric.
Print Assumptions cov_bilinear_add_left.
Print Assumptions cov_bilinear_add_right.
Print Assumptions port_var_add.
Print Assumptions port_var_scale.
Print Assumptions port_var_cross_terms_matter.

(* Print Assumptions for the remaining theorems/lemmas. *)
Print Assumptions dsum_add.
Print Assumptions dsum_app_r.
Print Assumptions dsum_cons_l.
Print Assumptions dsum_div.
Print Assumptions dsum_ext.
Print Assumptions dsum_nil_l.
Print Assumptions dsum_nil_r.
Print Assumptions dsum_scale.
Print Assumptions dsum_sub.
Print Assumptions dsum_swap.
Print Assumptions dsum_zero.
Print Assumptions fsum_add.
Print Assumptions fsum_app.
Print Assumptions fsum_cons.
Print Assumptions fsum_div.
Print Assumptions fsum_ext.
Print Assumptions fsum_scale.
Print Assumptions fsum_scale_r.
Print Assumptions fsum_sub.
Print Assumptions fsum_zero.
Print Assumptions mean_add.
Print Assumptions mean_dsum.
Print Assumptions mean_ext.
Print Assumptions mean_fsum.
Print Assumptions mean_scale.
Print Assumptions nq_neq_0.
Print Assumptions portfolio_variance_example.
Print Assumptions qsum_dsum_swap.
Print Assumptions qsum_fsum_swap.
Print Assumptions qsum_map_ext.
Print Assumptions sum_mul_dsum.
