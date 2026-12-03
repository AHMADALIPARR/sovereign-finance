From Coq Require Import ZArith List Bool Lia QArith.

Import ListNotations.
Require Import HawkNMA.
Require Import HawkProbability.
Open Scope Z_scope.
Open Scope Q_scope.

(* ADR-018 (parent ADR-016). Exact probability and Gaussian
   correspondence, FH23 eq (3)-(4) (HAWK-04). The discrete Gaussian
   weight is r^(n^2) with a RATIONAL base r in (0,1). Recovered
   in full from the supplied source. No truncation. *)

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

Lemma gauss_trunc_error (r : Q) (B B' : nat) :
  (0 < r)%Q -> (r < 1)%Q -> (B <= B')%nat ->
  (gsum r B' - gsum r B <=
   2 * (qpow (qpow r (S B)) (S B) / (1 - qpow r (S B))))%Q.
Proof.
  intros Hr0 Hr1 Hle.
  assert (Hgt : (gtail r B B' <=
    qpow (qpow r (S B)) (S B) / (1 - qpow r (S B)))%Q).
  { apply gtail_bound; assumption. }
  assert (Hsplit : (gsum r B' == gsum r B + 2 * gtail r B B')%Q).
  { apply gauss_mass_split; exact Hle. }
  rewrite Hsplit.
  assert (Heq : ((gsum r B + 2 * gtail r B B') - gsum r B ==
                 2 * gtail r B B')%Q) by ring.
  rewrite Heq.
  apply Qmult_le_compat_l'.
  - apply Qlt_le_weak. reflexivity.
  - exact Hgt.
Qed.

(* Normalised total-variation bound: the relative mass defect. *)
Lemma gauss_tv_bound (r : Q) (B B' : nat) :
  (0 < r)%Q -> (r < 1)%Q -> (B <= B')%nat ->
  (gsum r B' - gsum r B <=
   2 * (qpow (qpow r (S B)) (S B) / (1 - qpow r (S B))))%Q.
Proof.
  intros Hr0 Hr1 Hle.
  exact (gauss_trunc_error r B B' Hr0 Hr1 Hle).
Qed.

(* ---- Parity machinery ---- *)

Definition geven1 (r : Q) (N : nat) : Q :=
  fold_right Qplus 0 (map (fun n => if Nat.even n then gweightN r n else 0%Q) (seq 1 N)).
Definition godd1 (r : Q) (N : nat) : Q :=
  fold_right Qplus 0 (map (fun n => if Nat.even n then 0%Q else gweightN r n) (seq 1 N)).
Definition galt1 (r : Q) (N : nat) : Q :=
  fold_right Qplus 0 (map (fun n => if Nat.even n then gweightN r n else (- gweightN r n)%Q) (seq 1 N)).

Lemma sum_filter_partition (f g : nat -> Q) (l : list nat) :
  fold_right Qplus 0 (map (fun n => if Nat.even n then f n else g n) l)
  == (fold_right Qplus 0 (map (fun n => if Nat.even n then f n else 0%Q) l)
      + fold_right Qplus 0 (map (fun n => if Nat.even n then 0%Q else g n) l))%Q.
Proof.
  induction l as [|x l IH]; simpl.
  - ring.
  - destruct (Nat.even x); simpl; rewrite IH; ring.
Qed.

Lemma parity_partition (r : Q) (N : nat) :
  (gsum1 r N == geven1 r N + godd1 r N)%Q.
Proof.
  unfold gsum1, geven1, godd1.
  rewrite <- (sum_filter_partition (gweightN r) (gweightN r)).
  apply fold_right_Proper.
  - intros a b Hab c d Hcd. rewrite Hab, Hcd. reflexivity.
  - apply map_ext. intros n. destruct (Nat.even n); reflexivity.
Qed.

Lemma sum_filter_alt (r : Q) (N : nat) :
  (galt1 r N == geven1 r N - godd1 r N)%Q.
Proof.
  unfold galt1, geven1, godd1.
  induction (seq 1 N) as [|x l IH]; simpl.
  - ring.
  - destruct (Nat.even x); simpl; rewrite IH; ring.
Qed.

Lemma parity_diff (r : Q) (N : nat) :
  (geven1 r N - godd1 r N == galt1 r N)%Q.
Proof. rewrite sum_filter_alt. ring. Qed.

Lemma bernoulli_qpow (r : Q) (n : nat) :
  (0 <= r)%Q -> (r <= 1)%Q ->
  (gweightN r (S n) <= r * gweightN r n)%Q.
Proof.
  intros Hr0 Hr1. unfold gweightN.
  (* (S n)^2 = n^2 + 2n + 1, so r^((S n)^2) = r^(n^2) * r^(2n+1) <= r^(n^2) * r *)
  assert (Hexp : (S n * S n = n * n + (2 * n + 1))%nat) by lia.
  rewrite Hexp. rewrite qpow_add.
  apply Qmult_le_compat_r.
  - apply qpow_le_1.
    + exact Hr0.
    + (* r^(2n+1) <= r <= 1 when r <= 1 *)
      apply Qle_trans with r.
      * apply qpow_le_1; [exact Hr0|exact Hr1].
      * exact Hr1.
  - apply qpow_nonneg. exact Hr0.
Qed.

Lemma seq_split_pair (K : nat) :
  seq 1 (2 * K) = flat_map (fun k => [2 * k - 1; 2 * k]%list) (seq 1 K).
Proof.
  induction K as [|K IH].
  - reflexivity.
  - replace (2 * S K)%nat with (S (S (2 * K)))%nat by lia.
    rewrite (seq_S (S (2 * K)) 1).
    rewrite (seq_S (2 * K) 1).
    rewrite IH.
    rewrite flat_map_app.
    cbn [flat_map seq].
    replace (1 + 2 * K)%nat with (2 * K + 1)%nat by lia.
    replace (1 + S (2 * K))%nat with (2 * (S K))%nat by lia.
    replace (2 * S K - 1)%nat with (2 * K + 1)%nat by lia.
    replace (2 * S K)%nat with (2 * K + 2)%nat by lia.
    reflexivity.
Qed.

Definition gpairDiff (r : Q) (K : nat) : Q :=
  fold_right Qplus 0 (map (fun k =>
    (gweightN r (2 * k - 1) - gweightN r (2 * k))%Q) (seq 1 K)).

Definition gpairS (r : Q) (K : nat) : Q :=
  fold_right Qplus 0 (map (fun k =>
    ((Z.of_nat (4 * k - 1) # 1) * gweightN r (2 * k - 1))%Q) (seq 1 K)).

Lemma galt_pair (r : Q) (K : nat) :
  (galt1 r (2 * K) == - gpairDiff r K)%Q.
Proof.
  unfold galt1, gpairDiff.
  rewrite seq_split_pair.
  induction K as [|K IH].
  - simpl. ring.
  - rewrite (seq_S K 1). rewrite !map_app. rewrite !fold_right_app.
    rewrite (fold_right_Qplus_acc _ _). rewrite (fold_right_Qplus_acc _ _).
    cbn [map fold_right].
    replace (1 + K)%nat with (S K) by lia.
    assert (Heven : Nat.even (2 * S K) = true).
    { rewrite Nat.even_mul. reflexivity. }
    assert (Hodd : Nat.even (2 * S K - 1) = false).
    { replace (2 * S K - 1)%nat with (S (2 * K))%nat by lia.
      rewrite Nat.even_succ. rewrite Nat.even_mul. reflexivity. }
    rewrite Heven, Hodd.
    rewrite IH. ring.
Qed.

Lemma gpairDiff_term_bound (r : Q) (k : nat) :
  (1 <= k)%nat -> (0 <= r)%Q -> (r <= 1)%Q ->
  (gweightN r (2 * k - 1) - gweightN r (2 * k) <=
   (1 - r) * gweightN r (2 * k - 1))%Q.
Proof.
  intros Hk Hr0 Hr1.
  assert (Hle : (gweightN r (2 * k) <= r * gweightN r (2 * k - 1))%Q).
  { unfold gweightN.
    assert (Hexp : (2 * k = (2 * k - 1) + 1)%nat) by lia.
    rewrite Hexp. rewrite qpow_add.
    apply Qmult_le_compat_r.
    - exact Hr1.
    - apply qpow_nonneg. exact Hr0. }
  (* gweight(2k-1) - gweight(2k) >= gweight(2k-1) - r * gweight(2k-1) = (1-r)*... *)
  apply Qle_trans with (gweightN r (2 * k - 1) - r * gweightN r (2 * k - 1))%Q.
  - apply Qplus_le_compat.
    + apply Qle_refl.
    + apply Qopp_le_compat. exact Hle.
  - ring_simplify. apply Qle_refl.
Qed.

Lemma gpairDiff_nonneg (r : Q) (K : nat) :
  (0 < r)%Q -> (r < 1)%Q -> (0 <= gpairDiff r K)%Q.
Proof.
  intros Hr0 Hr1. unfold gpairDiff.
  induction (seq 1 K) as [|x l IH]; simpl.
  - apply Qle_refl.
  - apply Qle_trans with (0 + 0)%Q.
    + apply Qle_refl.
    + apply Qplus_le_compat.
      * assert (Hle : (gweightN r (2 * x) <= gweightN r (2 * x - 1))%Q).
        { unfold gweightN. apply qpow_mono_dec.
          - exact Hr0.
          - exact Hr1.
          - apply Nat.mul_le_mono; lia. }
        apply Qle_trans with (gweightN r (2 * x - 1) - gweightN r (2 * x - 1))%Q.
        -- unfold Qminus. rewrite Qplus_opp_r. apply Qle_refl.
        -- apply Qplus_le_compat.
           ++ apply Qle_refl.
           ++ apply Qopp_le_compat. exact Hle.
      * exact IH.
Qed.

Lemma sum_le_map (f g : nat -> Q) (l : list nat) :
  (forall x, In x l -> (f x <= g x)%Q) ->
  (fold_right Qplus 0 (map f l) <= fold_right Qplus 0 (map g l))%Q.
Proof.
  induction l as [|x l IH]; cbn [map fold_right].
  - intros _. apply Qle_refl.
  - intros H. apply Qplus_le_compat.
    + apply H. simpl. left. reflexivity.
    + apply IH. intros y Hy. apply H. simpl. right. exact Hy.
Qed.

Lemma gpairDiff_bound (r : Q) (K : nat) :
  (0 <= r)%Q -> (r <= 1)%Q ->
  (gpairDiff r K <= (1 - r) * gpairS r K)%Q.
Proof.
  intros Hr0 Hr1. unfold gpairDiff, gpairS.
  rewrite <- (sum_factor (1 - r)
    (fun k => (Z.of_nat (4 * k - 1) # 1) * gweightN r (2 * k - 1))
    (seq 1 K)).
  apply sum_le_map. intros x Hx. apply in_seq in Hx.
  apply gpairDiff_term_bound.
  - lia.
  - exact Hr0.
  - exact Hr1.
Qed.

Lemma galt1_succ_odd (r : Q) (K : nat) :
  (galt1 r (2 * K + 1)%nat == galt1 r (2 * K)%nat - gweightN r (2 * K + 1)%nat)%Q.
Proof.
  unfold galt1.
  replace (2 * K + 1)%nat with (S (2 * K))%nat by lia.
  rewrite (seq_S (2 * K)%nat 1%nat).
  rewrite map_app. rewrite fold_right_app.
  rewrite (fold_right_Qplus_acc
    (map (fun n => if Nat.even n then gweightN r n else - gweightN r n)
         (seq 1 (2 * K)%nat))
    (fold_right Qplus 0
      (map (fun n => if Nat.even n then gweightN r n else - gweightN r n)
           [(1 + 2 * K)%nat]))).
  cbn [map fold_right].
  assert (Hodd : Nat.even (1 + 2 * K)%nat = false).
  { rewrite Nat.even_add_mul_2. reflexivity. }
  rewrite Hodd.
  replace (1 + 2 * K)%nat with (2 * K + 1)%nat by lia.
  rewrite Qplus_0_r.
  replace (S (2 * K))%nat with (2 * K + 1)%nat by lia.
  ring.
Qed.

Lemma Qnat_nonneg (n : nat) : (0 <= (Z.of_nat n # 1))%Q.
Proof.
  destruct n as [|n'].
  - simpl. apply Qle_refl.
  - apply Qlt_le_weak. reflexivity.
Qed.

Lemma Qmult_nonneg' (x y : Q) :
  (0 <= x)%Q -> (0 <= y)%Q -> (0 <= x * y)%Q.
Proof.
  intros Hx Hy.
  apply Qle_trans with (0 * y)%Q.
  - rewrite Qmult_0_l. apply Qle_refl.
  - apply Qmult_le_compat_r.
    + exact Hx.
    + exact Hy.
Qed.

Lemma gpairS_nonneg (r : Q) (K : nat) :
  (0 <= r)%Q -> (0 <= gpairS r K)%Q.
Proof.
  intros Hr0. unfold gpairS. apply sum_nonneg. intros x Hx.
  apply Qmult_nonneg'.
  - apply Qnat_nonneg.
  - apply gweightN_nonneg. exact Hr0.
Qed.

Lemma parity_bias_bound_even (r : Q) (K : nat) :
  (0 < r)%Q -> (r < 1)%Q ->
  (- ((1 - r) * gpairS r K) <= geven1 r (2 * K)%nat - godd1 r (2 * K)%nat <=
   (1 - r) * gpairS r K)%Q.
Proof.
  intros Hr0 Hr1.
  assert (Hdiff : (geven1 r (2 * K)%nat - godd1 r (2 * K)%nat ==
                   - gpairDiff r K)%Q).
  { rewrite parity_diff. apply galt_pair. }
  assert (Hnn : (0 <= gpairDiff r K)%Q) by (apply gpairDiff_nonneg; assumption).
  assert (Hb : (gpairDiff r K <= (1 - r) * gpairS r K)%Q).
  { apply gpairDiff_bound; apply Qlt_le_weak; assumption. }
  assert (HnnS : (0 <= (1 - r) * gpairS r K)%Q).
  { apply Qmult_nonneg'.
    - apply Qle_trans with (r + - r)%Q.
      + rewrite Qplus_opp_r. apply Qle_refl.
      + apply Qplus_le_compat.
        * apply Qlt_le_weak. exact Hr1.
        * apply Qle_refl.
    - apply gpairS_nonneg. apply Qlt_le_weak. exact Hr0. }
  rewrite Hdiff.
  split.
  - apply Qopp_le_compat. exact Hb.
  - apply Qle_trans with 0%Q.
    + change 0 with (- 0)%Q. apply Qopp_le_compat. exact Hnn.
    + exact HnnS.
Qed.

Lemma parity_bias_bound_odd (r : Q) (K : nat) :
  (0 < r)%Q -> (r < 1)%Q ->
  (- ((1 - r) * gpairS r K + gweightN r (2 * K + 1)%nat) <=
   geven1 r (2 * K + 1)%nat - godd1 r (2 * K + 1)%nat <=
   (1 - r) * gpairS r K + gweightN r (2 * K + 1)%nat)%Q.
Proof.
  intros Hr0 Hr1.
  assert (Hdiff : (geven1 r (2 * K + 1)%nat - godd1 r (2 * K + 1)%nat ==
                   - (gpairDiff r K + gweightN r (2 * K + 1)%nat))%Q).
  { rewrite parity_diff. rewrite galt1_succ_odd. rewrite galt_pair. ring. }
  assert (Hnn : (0 <= gpairDiff r K)%Q) by (apply gpairDiff_nonneg; assumption).
  assert (Hb : (gpairDiff r K <= (1 - r) * gpairS r K)%Q).
  { apply gpairDiff_bound; apply Qlt_le_weak; assumption. }
  assert (HnnW : (0 <= gweightN r (2 * K + 1)%nat)%Q).
  { apply gweightN_nonneg. apply Qlt_le_weak. exact Hr0. }
  assert (HnnS : (0 <= (1 - r) * gpairS r K)%Q).
  { apply Qmult_nonneg'.
    - apply Qle_trans with (r + - r)%Q.
      + rewrite Qplus_opp_r. apply Qle_refl.
      + apply Qplus_le_compat.
        * apply Qlt_le_weak. exact Hr1.
        * apply Qle_refl.
    - apply gpairS_nonneg. apply Qlt_le_weak. exact Hr0. }
  rewrite Hdiff.
  split.
  - apply Qopp_le_compat.
    apply Qplus_le_compat.
    + exact Hb.
    + apply Qle_refl.
  - apply Qle_trans with 0%Q.
    + change 0 with (- 0)%Q. apply Qopp_le_compat.
      apply Qle_trans with (0 + 0)%Q.
      * apply Qle_refl.
      * apply Qplus_le_compat.
        -- exact Hnn.
        -- exact HnnW.
    + apply Qle_trans with (0 + 0)%Q.
      * apply Qle_refl.
      * apply Qplus_le_compat.
        -- exact HnnS.
        -- exact HnnW.
Qed.

End HawkGaussian.
