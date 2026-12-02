(* SpectralBounds.v -- Phase 11c: spectral bounds for proof-carrying
   embeddings. From a list of singular values (all non-negative, as
   column norms are), the spectral energy p_i = s_i^2 / sum s_j^2 lies
   in [0,1] and sums to 1, and the spectral entropy
   H = -sum p_i log2 p_i is non-negative. The upper bound
   H <= log2 (number of singular values) needs Jensen's inequality and
   is left as an open obligation for the next milestone (not stated here).
   AGPL-3.0-only. *)

Require Import List Reals Arith Lia Lra.
Require Import GramMatrix.
Import ListNotations.
Open Scope R_scope.

(* log base 2, via the natural log. *)
Definition log2 (x : R) : R := ln x / ln 2.

Lemma ln2_pos : 0 < ln 2.
Proof. rewrite <- ln_1. apply ln_increasing; lra. Qed.

Lemma log2_1 : log2 1 = 0.
Proof. unfold log2. rewrite ln_1. apply Rdiv_0_l. Qed.

Lemma log2_nonpos_of_le_1 :
  forall p, 0 < p -> p <= 1 -> log2 p <= 0.
Proof.
  intros p Hp0 Hp1. unfold log2.
  assert (Hlnp : ln p <= 0).
  { destruct (Rle_lt_or_eq_dec p 1 Hp1) as [Hlt|Heq].
    - rewrite <- ln_1. apply Rlt_le. apply ln_increasing; lra.
    - subst p. rewrite ln_1. lra. }
  assert (Hln2 : 0 < ln 2) by apply ln2_pos.
  rewrite Rdiv_def.
  assert (Hprod : 0 <= (- ln p) * / ln 2).
  { apply Rmult_le_pos.
    - lra.
    - apply Rlt_le. apply Rinv_0_lt_compat. exact Hln2. }
  lra.
Qed.

(* Spectral energy: p_i = s_i^2 / total, where total = sum s_j^2. *)
Definition spectral_total (s : nat -> R) (n : nat) : R :=
  sum_range (fun i => s i ^ 2) n.

Definition spectral_energy (s : nat -> R) (n : nat) (i : nat) : R :=
  s i ^ 2 / spectral_total s n.

Lemma spectral_total_nonneg :
  forall s n,
    (forall i, (i < n)%nat -> 0 <= s i) ->
    0 <= spectral_total s n.
Proof.
  intros s n Hs. unfold spectral_total.
  apply sum_range_nonneg. intros k _.
  apply pow2_ge_0.
Qed.

Lemma spectral_energy_nonneg :
  forall s n i,
    (forall k, (k < n)%nat -> 0 <= s k) ->
    0 < spectral_total s n ->
    0 <= spectral_energy s n i.
Proof.
  intros s n i Hs Htot. unfold spectral_energy.
  rewrite Rdiv_def.
  apply Rmult_le_pos.
  - apply pow2_ge_0.
  - apply Rlt_le. apply Rinv_0_lt_compat. exact Htot.
Qed.

Lemma spectral_energy_le_1 :
  forall s n i,
    (forall k, (k < n)%nat -> 0 <= s k) ->
    (i < n)%nat ->
    0 < spectral_total s n ->
    spectral_energy s n i <= 1.
Proof.
  intros s n i Hs Hi Htot. unfold spectral_energy.
  assert (Ha : s i ^ 2 <= spectral_total s n).
  { unfold spectral_total.
    apply (sum_range_ge_term (fun k => s k ^ 2) n i).
    - intros k _. apply pow2_ge_0.
    - exact Hi. }
  rewrite Rdiv_def.
  replace 1 with (spectral_total s n * / spectral_total s n)
    by (field; lra).
  apply Rmult_le_compat_r.
  - apply Rlt_le. apply Rinv_0_lt_compat. exact Htot.
  - exact Ha.
Qed.

(* The spectral energies sum to 1. *)
Lemma spectral_energy_sum_1 :
  forall s n,
    0 < spectral_total s n ->
    sum_range (fun i => spectral_energy s n i) n = 1.
Proof.
  intros s n Htot. unfold spectral_energy, spectral_total.
  unfold spectral_total in Htot.
  rewrite (sum_range_ext
             (fun i => s i ^ 2 / sum_range (fun k => s k ^ 2) n)
             (fun i => / sum_range (fun k => s k ^ 2) n * s i ^ 2) n).
  2:{ intros i _. rewrite Rdiv_def. apply Rmult_comm. }
  rewrite sum_range_scal.
  rewrite Rinv_l.
  - reflexivity.
  - lra.
Qed.

(* One entropy term: 0 when p = 0 (the 0 * log 0 convention), else
   -p * log2 p. *)
Definition entropy_term (p : R) : R :=
  if Rle_dec p 0 then 0 else - p * log2 p.

Lemma entropy_term_nonneg :
  forall p, 0 <= p -> p <= 1 -> 0 <= entropy_term p.
Proof.
  intros p Hp0 Hp1. unfold entropy_term.
  destruct (Rle_dec p 0) as [Hp|Hp].
  - lra.
  - assert (0 < p) by lra.
    assert (log2 p <= 0) by (apply log2_nonpos_of_le_1; assumption).
    assert (0 <= - p * log2 p).
    { replace (- p * log2 p) with (p * (- log2 p)) by ring.
      apply Rmult_le_pos; lra. }
    lra.
Qed.

(* Spectral entropy: the sum of the entropy terms over the energies. *)
Definition spectral_entropy (s : nat -> R) (n : nat) : R :=
  sum_range (fun i => entropy_term (spectral_energy s n i)) n.

Lemma spectral_entropy_nonneg :
  forall s n,
    (forall k, (k < n)%nat -> 0 <= s k) ->
    0 < spectral_total s n ->
    0 <= spectral_entropy s n.
Proof.
  intros s n Hs Htot. unfold spectral_entropy.
  apply sum_range_nonneg. intros i Hi.
  apply entropy_term_nonneg.
  - apply spectral_energy_nonneg; assumption.
  - apply spectral_energy_le_1; assumption.
Qed.
