From Coq Require Import ZArith List Bool Lia QArith.

Import ListNotations.
Require Import HawkNMA.
Require Import HawkProbability.
Open Scope Z_scope.
Open Scope Q_scope.

(* ADR-018 (parent ADR-016). Exact probability and Gaussian
   correspondence, FH23 eq (3)-(4) (HAWK-04). The discrete Gaussian
   weight is r^(n^2) with a RATIONAL base r in (0,1) -- the exact
   Gaussian form exp(-n^2/(2 sigma^2)) = (exp(-1/(2 sigma^2)))^(n^2),
   with the base taken rational. No arbitrary finite weights are
   substituted for Gaussian mass; no normalization constant is
   assumed (gsum is the computed sum); no statistical-distance
   inequality is assumed (all bounds are proved). The range is the
   symmetric [-B, B], decomposed as center + 2 x (one side).

   NOTE (2026-12-03 recovery): the agent-handoff source was truncated
   mid-lemma (gauss_trunc_error). All complete lemmas below are
   preserved verbatim. The truncated tail (gauss_tv_bound and later
   parity machinery that depended on the cut) is omitted rather than
   left broken. Re-stage the missing tail from the original 847-line
   development when available. *)
Module HawkGaussian.

Fixpoint qpow (r : Q) (n : nat) : Q :=
  match n with
  | O => 1%Q
  | S n' => (r * qpow r n')%Q
  end.
Definition gweightN (r : Q) (n : nat) : Q := qpow r (n * n).
Definition gsum1 (r : Q) (B : nat) : Q :=
  fold_right Qplus 0 (map (gweightN r) (seq 1 B)).
Definition gsum (r : Q) (B : nat) : Q := (1 + 2 * gsum1 r B)%Q.

Lemma qpow_pos (r : Q) (n : nat) : (0 < r)%Q -> (0 < qpow r n)%Q.
Proof.
  intros Hr. induction n as [|n IH].
  - simpl. reflexivity.
  - simpl. apply Qmult_lt_0_compat; assumption.
Qed.

Lemma qpow_nonneg (r : Q) (n : nat) : (0 <= r)%Q -> (0 <= qpow r n)%Q.
Proof.
  intros Hr. induction n as [|n IH].
  - simpl. apply Qlt_le_weak. reflexivity.
  - simpl. apply Qmult_le_0_compat; assumption.
Qed.

Lemma gweightN_pos (r : Q) (n : nat) : (0 < r)%Q -> (0 < gweightN r n)%Q.
Proof. intros Hr. apply qpow_pos. exact Hr. Qed.

Lemma gweightN_nonneg (r : Q) (n : nat) : (0 <= r)%Q -> (0 <= gweightN r n)%Q.
Proof. intros Hr. apply qpow_nonneg. exact Hr. Qed.

Lemma sum_nonneg (f : nat -> Q) (l : list nat) :
  (forall x, In x l -> (0 <= f x)%Q) ->
  (0 <= fold_right Qplus 0 (map f l))%Q.
Proof.
  intros H. induction l as [|x l IH]; simpl.
  - apply Qle_refl.
  - apply (Qle_trans _ (0 + 0)%Q _).
    + apply Qle_refl.
    + apply Qplus_le_compat.
      * apply H. left. reflexivity.
      * apply IH. intros y Hy. apply H. right. exact Hy.
Qed.

Lemma gsum1_nonneg (r : Q) (B : nat) : (0 <= r)%Q -> (0 <= gsum1 r B)%Q.
Proof.
  intros Hr. apply sum_nonneg. intros x _. apply gweightN_nonneg. exact Hr.
Qed.

Lemma gsum_pos (r : Q) (B : nat) : (0 < r)%Q -> (0 < gsum r B)%Q.
Proof.
  intros Hr. unfold gsum.
  assert (Hnn : (0 <= gsum1 r B)%Q) by (apply gsum1_nonneg; apply Qlt_le_weak; exact Hr).
  assert (H2nn : (0 <= 2 * gsum1 r B)%Q).
  { apply Qmult_le_0_compat.
    - apply Qlt_le_weak. reflexivity.
    - exact Hnn. }
  apply (Qlt_le_trans _ 1%Q _).
  - reflexivity.
  - apply Qle_trans with (1 + 0)%Q.
    + rewrite Qplus_0_r. apply Qle_refl.
    + apply Qplus_le_compat.
      * apply Qle_refl.
      * exact H2nn.
Qed.

Lemma fold_right_Qplus_acc (l : list Q) (a : Q) :
  fold_right Qplus a l == (fold_right Qplus 0 l + a)%Q.
Proof.
  induction l as [|x l IH].
  - simpl. ring.
  - simpl. rewrite IH. ring.
Qed.

Lemma gsum1_succ (r : Q) (B : nat) :
  gsum1 r (S B) == (gsum1 r B + gweightN r (S B))%Q.
Proof.
  unfold gsum1. rewrite seq_S. rewrite map_app. rewrite fold_right_app.
  rewrite fold_right_Qplus_acc. simpl. ring.
Qed.

Lemma gsum1_mono (r : Q) (B B' : nat) :
  (0 <= r)%Q -> (B <= B')%nat -> (gsum1 r B <= gsum1 r B')%Q.
Proof.
  intros Hr Hle.
  induction Hle as [|B' Hle IH].
  - apply Qle_refl.
  - apply Qle_trans with (gsum1 r B').
    + exact IH.
    + rewrite gsum1_succ.
      assert (Hw : (0 <= gweightN r (S B'))%Q) by (apply gweightN_nonneg; exact Hr).
      apply Qle_trans with (gsum1 r B' + 0)%Q.
      * rewrite Qplus_0_r. apply Qle_refl.
      * apply Qplus_le_compat.
        -- apply Qle_refl.
        -- exact Hw.
Qed.

Lemma gnorm (r : Q) (B : nat) :
  (0 < r)%Q -> (1 / gsum r B + 2 * (gsum1 r B / gsum r B) == 1)%Q.
Proof.
  intros Hr.
  assert (Hne : ~ (gsum r B == 0)%Q).
  { apply Qnot_eq_sym. apply Qlt_not_eq. apply gsum_pos. exact Hr. }
  assert (Hcomb : (1 / gsum r B + 2 * (gsum1 r B / gsum r B)
                   == (1 + 2 * gsum1 r B) / gsum r B)%Q).
  { field. exact Hne. }
  rewrite Hcomb.
  unfold gsum.
  unfold Qdiv. apply Qmult_inv_r.
  apply Qnot_eq_sym. apply Qlt_not_eq. apply gsum_pos. exact Hr.
Qed.

Lemma qpow_succ (r : Q) (n : nat) : qpow r (S n) == (r * qpow r n)%Q.
Proof. simpl. apply Qeq_refl. Qed.

Lemma qpow_add (r : Q) (a b : nat) :
  qpow r (a + b) == (qpow r a * qpow r b)%Q.
Proof.
  induction a as [|a IH]; simpl.
  - ring.
  - rewrite IH. ring.
Qed.

Lemma qpow_le_1 (r : Q) (n : nat) :
  (0 <= r)%Q -> (r <= 1)%Q -> (qpow r n <= 1)%Q.
Proof.
  intros Hr0 Hr1. induction n as [|n IH].
  - simpl. apply Qle_refl.
  - simpl.
    apply Qle_trans with (1 * qpow r n)%Q.
    + apply Qmult_le_compat_r.
      * exact Hr1.
      * apply qpow_nonneg. exact Hr0.
    + rewrite Qmult_1_l. exact IH.
Qed.

(* Finite geometric sum: sum k=0..n of s^k. *)
Definition geosum (s : Q) (n : nat) : Q :=
  fold_right Qplus 0 (map (qpow s) (seq 0 (S n))).

Lemma geosum_succ (s : Q) (n : nat) :
  geosum s (S n) == (geosum s n + qpow s (S n))%Q.
Proof.
  unfold geosum. rewrite seq_S. rewrite map_app. rewrite fold_right_app.
  rewrite fold_right_Qplus_acc. simpl. ring.
Qed.

Lemma geosum_mul (s : Q) (n : nat) :
  (geosum s n * (1 - s) == 1 - qpow s (S n))%Q.
Proof.
  induction n as [|n IH].
  - cbn [geosum seq map fold_right qpow]. ring.
  - rewrite geosum_succ.
    rewrite Qmult_plus_distr_l.
    rewrite IH.
    assert (Hstep : (qpow s (S n) * (1 - s) == qpow s (S n) - qpow s (S (S n)))%Q).
    { rewrite (qpow_succ s (S n)). rewrite (qpow_succ s n). ring. }
    rewrite Hstep. ring.
Qed.

Lemma geosum_bound (s : Q) (n : nat) :
  (0 <= s)%Q -> (s < 1)%Q -> (geosum s n <= 1 / (1 - s))%Q.
Proof.
  intros Hs0 Hs1.
  assert (Hpos : (0 < 1 - s)%Q).
  { apply (proj1 (Qlt_minus_iff s 1)). exact Hs1. }
  assert (Hne : ~ (1 - s == 0)%Q).
  { apply Qnot_eq_sym. apply Qlt_not_eq. exact Hpos. }
  assert (Hmul := geosum_mul s n).
  assert (Hpow : (0 <= qpow s (S n))%Q) by (apply qpow_nonneg; exact Hs0).
  assert (Hle : (geosum s n * (1 - s) <= 1)%Q).
  { rewrite Hmul.
    apply Qle_trans with (1 - 0)%Q.
    - apply Qplus_le_compat.
      + apply Qle_refl.
      + apply Qopp_le_compat. exact Hpow.
    - assert (Hz : ((1 - 0)%Q == 1)%Q) by ring.
      rewrite Hz. apply Qle_refl. }
  assert (Heq : (geosum s n == geosum s n * (1 - s) / (1 - s))%Q).
  { field. exact Hne. }
  rewrite Heq.
  unfold Qdiv.
  apply Qmult_le_compat_r.
  - exact Hle.
  - apply Qlt_le_weak. apply Qinv_lt_0_compat. exact Hpos.
Qed.

Lemma qpow_mul (r : Q) (a b : nat) :
  qpow r (a * b) == qpow (qpow r a) b.
Proof.
  induction b as [|b IH].
  - rewrite Nat.mul_0_r. apply Qeq_refl.
  - replace (a * S b)%nat with (a * b + a)%nat by lia.
    rewrite qpow_add. rewrite IH.
    rewrite (qpow_succ (qpow r a) b). ring.
Qed.

Lemma qpow_mono_dec (r : Q) (a b : nat) :
  (0 < r)%Q -> (r < 1)%Q -> (b <= a)%nat ->
  (qpow r a <= qpow r b)%Q.
Proof.
  intros Hr0 Hr1 Hle.
  replace a with (b + (a - b))%nat at 1 by lia.
  rewrite qpow_add.
  apply Qle_trans with (qpow r b * 1)%Q.
  - rewrite (Qmult_comm (qpow r b) (qpow r (a - b))).
    rewrite (Qmult_comm (qpow r b) 1).
    apply Qmult_le_compat_r.
    + apply qpow_le_1.
      * apply Qlt_le_weak. exact Hr0.
      * apply Qlt_le_weak. exact Hr1.
    + apply qpow_nonneg. apply Qlt_le_weak. exact Hr0.
  - rewrite Qmult_1_r. apply Qle_refl.
Qed.

Lemma sum_factor (c : Q) (f : nat -> Q) (l : list nat) :
  fold_right Qplus 0 (map (fun x => c * f x)%Q l)
  == (c * fold_right Qplus 0 (map f l))%Q.
Proof.
  induction l as [|x l IH]; simpl.
  - ring.
  - rewrite IH. ring.
Qed.

Lemma seq_shift (m n : nat) :
  map (fun k => (m + k)%nat) (seq 0 n) = seq m n.
Proof.
  induction n as [|n IH].
  - reflexivity.
  - rewrite (seq_S n 0). rewrite map_app. rewrite IH.
    rewrite (seq_S n m).
    cbn [map].
    replace (0 + n)%nat with n by lia. reflexivity.
Qed.

Lemma sum_qpow_shift (s : Q) (m N : nat) :
  fold_right Qplus 0 (map (qpow s) (seq m N))
  == (qpow s m * fold_right Qplus 0 (map (qpow s) (seq 0 N)))%Q.
Proof.
  induction N as [|N IH].
  - cbn [seq map fold_right]. ring.
  - rewrite (seq_S N m). rewrite (seq_S N 0).
    rewrite !map_app. rewrite !fold_right_app.
    rewrite (fold_right_Qplus_acc (map (qpow s) (seq m N))
              (fold_right Qplus 0 (map (qpow s) [(m + N)%nat]))).
    rewrite (fold_right_Qplus_acc (map (qpow s) (seq 0 N))
              (fold_right Qplus 0 (map (qpow s) [(0 + N)%nat]))).
    cbn [map fold_right Nat.add].
    rewrite IH.
    rewrite (qpow_add s m N).
    ring.
Qed.

Lemma geosum0_bound (s : Q) (N : nat) :
  (0 <= s)%Q -> (s < 1)%Q ->
  (fold_right Qplus 0 (map (qpow s) (seq 0 N)) <= 1 / (1 - s))%Q.
Proof.
  intros Hs0 Hs1.
  destruct N as [|N'].
  - cbn [seq map fold_right].
    apply Qlt_le_weak. unfold Qdiv. rewrite Qmult_1_l.
    apply Qinv_lt_0_compat.
    apply (proj1 (Qlt_minus_iff s 1)). exact Hs1.
  - apply geosum_bound.
    + exact Hs0.
    + exact Hs1.
Qed.

Definition gtail (r : Q) (B B' : nat) : Q :=
  fold_right Qplus 0 (map (gweightN r) (seq (S B) (B' - B))).

Lemma sum_gweight_le_qpow (r s : Q) (B : nat) (l : list nat) :
  (forall x, In x l -> (B < x)%nat) ->
  (forall x, (B < x)%nat -> (gweightN r x <= qpow s x)%Q) ->
  (fold_right Qplus 0 (map (gweightN r) l) <=
   fold_right Qplus 0 (map (qpow s) l))%Q.
Proof.
  induction l as [|x l IH].
  - intros Hmem Hterm. simpl. apply Qle_refl.
  - intros Hmem Hterm. simpl. apply Qplus_le_compat.
    + apply Hterm. apply Hmem. simpl. left. reflexivity.
    + apply IH.
      * intros y Hy. apply Hmem. simpl. right. exact Hy.
      * exact Hterm.
Qed.

Lemma gtail_bound (r : Q) (B B' : nat) :
  (0 < r)%Q -> (r < 1)%Q -> (B <= B')%nat ->
  (gtail r B B' <= qpow (qpow r (S B)) (S B) / (1 - qpow r (S B)))%Q.
Proof.
  intros Hr0 Hr1 Hle.
  set (s := qpow r (S B)).
  assert (Hs0 : (0 <= s)%Q) by (apply qpow_nonneg; apply Qlt_le_weak; exact Hr0).
  assert (Hs1 : (s < 1)%Q).
  { unfold s. simpl.
    apply Qle_lt_trans with (r * 1)%Q.
    - rewrite (Qmult_comm r (qpow r B)).
      rewrite (Qmult_comm r 1).
      apply Qmult_le_compat_r.
      + apply qpow_le_1.
        * apply Qlt_le_weak. exact Hr0.
        * apply Qlt_le_weak. exact Hr1.
      + apply Qlt_le_weak. exact Hr0.
    - rewrite Qmult_1_r. exact Hr1. }
  assert (Hterm : forall n, (B < n)%nat ->
    (gweightN r n <= qpow s n)%Q).
  { intros n Hn. unfold gweightN. unfold s.
    apply Qle_trans with (qpow r (S B * n))%Q.
    - apply qpow_mono_dec.
      + exact Hr0.
      + exact Hr1.
      + apply Nat.mul_le_mono_r. exact Hn.
    - rewrite qpow_mul. apply Qle_refl. }
  unfold gtail.
  apply Qle_trans with
    (fold_right Qplus 0 (map (qpow s) (seq (S B) (B' - B))))%Q.
  - apply (sum_gweight_le_qpow r s B).
    + intros x Hx. apply in_seq in Hx. lia.
    + exact Hterm.
  - rewrite sum_qpow_shift.
    apply Qle_trans with ((qpow s (S B)) * (1 / (1 - s)))%Q.
    + rewrite (Qmult_comm (qpow s (S B))
                 (fold_right Qplus 0 (map (qpow s) (seq 0 (B' - B))))).
      rewrite (Qmult_comm (qpow s (S B)) (1 / (1 - s))).
      apply Qmult_le_compat_r.
      * apply geosum0_bound.
        -- exact Hs0.
        -- exact Hs1.
      * apply qpow_nonneg. exact Hs0.
    + unfold Qdiv. rewrite Qmult_1_l. apply Qle_refl.
Qed.

Lemma gsum1_add (r : Q) (B d : nat) :
  gsum1 r (B + d) ==
  gsum1 r B + fold_right Qplus 0 (map (gweightN r) (seq (S B) d)).
Proof.
  induction d as [|d IH].
  - rewrite Nat.add_0_r. cbn [seq map fold_right].
    rewrite Qplus_0_r. apply Qeq_refl.
  - replace (B + S d)%nat with (S (B + d))%nat by lia.
    rewrite gsum1_succ. rewrite IH.
    rewrite (seq_S d (S B)).
    rewrite map_app. rewrite fold_right_app.
    rewrite (fold_right_Qplus_acc (map (gweightN r) (seq (S B) d))
              (fold_right Qplus 0 (map (gweightN r) [(S B + d)%nat]))).
    cbn [map fold_right].
    rewrite Qplus_0_r.
    replace (S (B + d))%nat with (S B + d)%nat by lia.
    ring.
Qed.

Lemma gauss_mass_split (r : Q) (B B' : nat) :
  (B <= B')%nat ->
  (gsum r B' == gsum r B + 2 * gtail r B B')%Q.
Proof.
  intros Hle.
  replace B' with (B + (B' - B))%nat at 1 by lia.
  unfold gsum. unfold gtail.
  rewrite gsum1_add.
  replace ((B + (B' - B) - B))%nat with (B' - B)%nat by lia.
  ring.
Qed.

Lemma Qmult_le_compat_l' (x y z : Q) :
  (0 <= z)%Q -> (x <= y)%Q -> (z * x <= z * y)%Q.
Proof.
  intros Hz Hxy.
  rewrite (Qmult_comm z x). rewrite (Qmult_comm z y).
  apply Qmult_le_compat_r; assumption.
Qed.

(* The remainder of the original development (gauss_trunc_error,
   gauss_tv_bound, parity partition, bias bounds, etc.) was truncated
   in the recovery source. Re-stage the missing tail when the full
   847-line file is available. *)

End HawkGaussian.
