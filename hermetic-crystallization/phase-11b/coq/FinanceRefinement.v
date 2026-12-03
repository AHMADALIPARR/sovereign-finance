(* Phase 11.B — Coq: sovereign financial refinement. *)
(* SPDX-License-Identifier: AGPL-3.0-only *)
(*
   The admitted compiler operations connected to the financial
   theories: ledger conservation, double-entry balance,
   settlement consistency, rounding bounds, present value, and
   portfolio variance. All amounts are exact integers (Z); no
   floating-point value enters exact balance accounting. An
   FP64-to-ledger conversion needs an explicit rounding contract
   (the [round_div] bound below); the conversion contract itself
   is proved below ([fp64_to_ledger_error],
   [ledger_convert_conservation], [balanced_conversion];
   PH11B-FIN-001). The propositions mirror the
   repo's coq/ theories (LedgerConservation, DoubleEntry,
   Settlement, RoundingBounds, NetPresentValue,
   PortfolioVariance); this file is self-contained and does not
   import them (they are UNCHECKED in the repo), so the
   correspondence is by proposition, not by import.
*)

From Coq Require Import ZArith List Bool Lia.
Require Import Phase11B.CloqBridge.
Import ListNotations.
Open Scope Z_scope.

(* --- exact integer sums --- *)

Fixpoint zsum (xs : list Z) : Z :=
  match xs with
  | [] => 0
  | x :: rest => x + zsum rest
  end.

Lemma zsum_app : forall xs ys,
  zsum (xs ++ ys) = zsum xs + zsum ys.
Proof.
  induction xs as [| x rest IH]; intros ys; simpl.
  - lia.
  - rewrite IH. lia.
Qed.

Lemma zsum_nonneg : forall xs,
  (forall x, In x xs -> 0 <= x) -> 0 <= zsum xs.
Proof.
  intros xs H. revert H.
  induction xs as [| x rest IH]; intros H; simpl.
  - lia.
  - assert (0 <= x) by (apply H; left; reflexivity).
    assert (0 <= zsum rest)
      by (apply IH; intros y Hy; apply H; right; exact Hy).
    lia.
Qed.

(* --- ledger conservation and double entry --- *)

Record txn : Type := mkTxn {
  txn_debit : Z;
  txn_credit : Z
}.

Definition balanced_txn (t : txn) : Prop :=
  txn_debit t = txn_credit t.

Definition ledger_balanced (ts : list txn) : Prop :=
  zsum (map txn_debit ts) = zsum (map txn_credit ts).

Lemma balanced_all : forall ts,
  (forall t, In t ts -> balanced_txn t) -> ledger_balanced ts.
Proof.
  intros ts H. revert H.
  induction ts as [| t rest IH]; intros H; simpl.
  - reflexivity.
  - assert (balanced_txn t) by (apply H; left; reflexivity).
    assert (ledger_balanced rest)
      by (apply IH; intros u Hu; apply H; right; exact Hu).
    unfold balanced_txn in *. unfold ledger_balanced in *.
    simpl in *. lia.
Qed.

(* Conservation: the total debit equals the total credit, so no
   value is created or destroyed by a balanced ledger. *)
Theorem conservation : forall ts,
  (forall t, In t ts -> balanced_txn t) ->
  zsum (map txn_debit ts) = zsum (map txn_credit ts).
Proof.
  intros ts H. apply balanced_all. exact H.
Qed.

(* --- settlement consistency --- *)

(* A settlement is consistent when the settled amounts sum to
   exactly the obligations they settle. *)
Definition settlement_consistent (obligations settled : list Z) : Prop :=
  zsum settled = zsum obligations.

Lemma settle_in_full : forall obligations,
  settlement_consistent obligations obligations.
Proof. intros o. unfold settlement_consistent. reflexivity. Qed.

Lemma settle_app : forall o1 o2 s1 s2,
  settlement_consistent o1 s1 -> settlement_consistent o2 s2 ->
  settlement_consistent (o1 ++ o2) (s1 ++ s2).
Proof.
  intros o1 o2 s1 s2 H1 H2.
  unfold settlement_consistent in *.
  rewrite !zsum_app. lia.
Qed.

(* --- rounding bounds (the FP64-to-ledger contract) --- *)

(* Round half up, for n >= 0 and d > 0. The rounding error is
   at most half the divisor: the rounded value times d stays
   within d/2 of n. *)
Definition round_div (n d : Z) : Z := (n + d / 2) / d.

Lemma round_div_error : forall n d,
  0 <= n -> 0 < d ->
  Z.abs (round_div n d * d - n) <= d / 2.
Proof.
  intros n d Hn Hd.
  unfold round_div.
  assert (Hdivmod : n + d / 2 = d * ((n + d / 2) / d) + (n + d / 2) mod d)
    by (apply Z.div_mod; lia).
  assert (Hbound : 0 <= (n + d / 2) mod d < d)
    by (apply Z.mod_pos_bound; lia).
  assert (Hd2 : 0 <= d / 2) by (apply Z.div_pos; lia).
  (* nia treats [d / 2] as an opaque atom, so give it the
     relation between [d / 2] and [d] explicitly. *)
  assert (Hdmod : d = 2 * (d / 2) + d mod 2)
    by (apply Z.div_mod; lia).
  assert (Hdmod_bound : 0 <= d mod 2 < 2)
    by (apply Z.mod_pos_bound; lia).
  apply Z.abs_le. split; nia.
Qed.

(* --- FIN-001: FP64-to-ledger conversion contract --- *)

Lemma round_div_nonneg : forall n d,
  0 <= n -> 0 < d -> 0 <= round_div n d.
Proof.
  intros n d Hn Hd. unfold round_div.
  apply Z.div_pos; [| lia].
  assert (0 <= d / 2) by (apply Z.div_pos; lia). lia.
Qed.

(* Convert an exact dyadic value m * 2^e to integer ledger units
   at [scale] (units per 1.0), rounding half away from zero. *)
Definition fp64_to_ledger (d : dyadic) (scale : Z) : Z :=
  let '(m, e) := d in
  if 0 <=? e then m * 2 ^ e * scale
  else
    let den := 2 ^ (- e) in
    if 0 <=? m then round_div (m * scale) den
    else - round_div ((- m) * scale) den.

Lemma fp64_to_ledger_nonneg : forall d scale,
  0 <= fst d -> 0 < scale -> 0 <= fp64_to_ledger d scale.
Proof.
  intros [m e] scale Hm Hs. simpl in Hm.
  unfold fp64_to_ledger.
  destruct (0 <=? e) eqn:He.
  - apply Z.leb_le in He.
    assert (Hpow : 0 < 2 ^ e) by (apply Z.pow_pos_nonneg; lia).
    apply Z.mul_nonneg_nonneg; [apply Z.mul_nonneg_nonneg; lia | lia].
  - apply Z.leb_gt in He.
    destruct (0 <=? m) eqn:Hm2.
    + apply round_div_nonneg; [| apply Z.pow_pos_nonneg; lia].
      apply Z.mul_nonneg_nonneg; lia.
    + apply Z.leb_gt in Hm2. lia.
Qed.

Lemma fp64_to_ledger_exact_nonneg_exp : forall m e scale,
  0 <= e -> fp64_to_ledger (m, e) scale = m * 2 ^ e * scale.
Proof.
  intros m e scale He. unfold fp64_to_ledger.
  destruct (0 <=? e) eqn:He2.
  - reflexivity.
  - apply Z.leb_gt in He2. lia.
Qed.

(* The per-item error bound: scaled by 2^K, the converted value
   is within half a ledger unit (2^K / 2) of the exact value. *)
Lemma fp64_to_ledger_error : forall m e scale K,
  0 <= K -> 0 < scale -> - K <= e ->
  Z.abs (fp64_to_ledger (m, e) scale * 2 ^ K
         - m * scale * 2 ^ (K + e)) <= 2 ^ K / 2.
Proof.
  intros m e scale K HK Hs HKe.
  destruct (Z_le_gt_dec 0 e) as [He | He].
  - (* e >= 0: conversion is exact *)
    rewrite fp64_to_ledger_exact_nonneg_exp by lia.
    assert (Hpow : 2 ^ (K + e) = 2 ^ K * 2 ^ e)
      by (rewrite Z.pow_add_r by lia; reflexivity).
    rewrite Hpow.
    replace (m * 2 ^ e * scale * 2 ^ K - m * scale * (2 ^ K * 2 ^ e))
      with 0 by ring.
    rewrite Z.abs_0.
    assert (0 < 2 ^ K) by (apply Z.pow_pos_nonneg; lia).
    apply Z.div_pos; lia.
  - (* e < 0: rounding error, at most half a unit *)
    assert (HK1 : 1 <= K) by lia.
    assert (HKe0 : 0 <= K + e) by lia.
    assert (Hne : 0 < - e) by lia.
    assert (HpowK : 2 ^ K = 2 ^ (- e) * 2 ^ (K + e)).
    { rewrite <- Z.pow_add_r by lia. f_equal. lia. }
    unfold fp64_to_ledger.
    destruct (0 <=? e) eqn:He2; [apply Z.leb_le in He2; lia |].
    destruct (Z_le_gt_dec 0 m) as [Hm | Hm].
    + (* m >= 0 *)
      destruct (0 <=? m) eqn:Hm2; [| apply Z.leb_gt in Hm2; lia].
      assert (Hdpos : 0 < 2 ^ (- e)) by (apply Z.pow_pos_nonneg; lia).
      assert (Hq : 0 < 2 ^ (K + e)) by (apply Z.pow_pos_nonneg; lia).
      assert (Hrd : Z.abs (round_div (m * scale) (2 ^ (- e)) * 2 ^ (- e)
                            - m * scale) <= 2 ^ (- e) / 2).
      { apply round_div_error; [apply Z.mul_nonneg_nonneg; lia | lia]. }
      assert (Hd2 : 2 ^ (- e) / 2 = 2 ^ (- e - 1)).
      { assert (Hpow2 : 2 ^ (- e) = 2 * 2 ^ (- e - 1)).
        { rewrite <- (Z.pow_succ_r 2 (- e - 1)) by lia. f_equal. lia. }
        rewrite Hpow2. rewrite Z.mul_comm. rewrite Z.div_mul by lia.
        reflexivity. }
      assert (Hhalf : 2 ^ (- e) / 2 * 2 ^ (K + e) = 2 ^ K / 2).
      { rewrite Hd2.
        assert (H1 : 2 ^ (- e - 1) * 2 ^ (K + e) = 2 ^ (K - 1)).
        { rewrite <- Z.pow_add_r by lia. f_equal. lia. }
        rewrite H1.
        assert (H2 : 2 ^ K = 2 * 2 ^ (K - 1)).
        { rewrite <- (Z.pow_succ_r 2 (K - 1)) by lia. f_equal. lia. }
        rewrite H2. rewrite Z.mul_comm. rewrite Z.div_mul by lia.
        reflexivity. }
      rewrite HpowK at 1.
      replace (round_div (m * scale) (2 ^ (- e)) * (2 ^ (- e) * 2 ^ (K + e))
               - m * scale * 2 ^ (K + e))
        with ((round_div (m * scale) (2 ^ (- e)) * 2 ^ (- e) - m * scale)
              * 2 ^ (K + e)) by ring.
      rewrite Z.abs_mul.
      rewrite (Z.abs_eq (2 ^ (K + e))) by lia.
      rewrite <- Hhalf.
      apply Z.mul_le_mono_nonneg; [lia | exact Hrd | lia | lia].
    + (* m < 0 *)
      destruct (0 <=? m) eqn:Hm2; [apply Z.leb_le in Hm2; lia |].
      assert (Hdpos : 0 < 2 ^ (- e)) by (apply Z.pow_pos_nonneg; lia).
      assert (Hq : 0 < 2 ^ (K + e)) by (apply Z.pow_pos_nonneg; lia).
      assert (Hrd : Z.abs (round_div ((- m) * scale) (2 ^ (- e)) * 2 ^ (- e)
                            - (- m) * scale) <= 2 ^ (- e) / 2).
      { apply round_div_error; [apply Z.mul_nonneg_nonneg; lia | lia]. }
      assert (Hd2 : 2 ^ (- e) / 2 = 2 ^ (- e - 1)).
      { assert (Hpow2 : 2 ^ (- e) = 2 * 2 ^ (- e - 1)).
        { rewrite <- (Z.pow_succ_r 2 (- e - 1)) by lia. f_equal. lia. }
        rewrite Hpow2. rewrite Z.mul_comm. rewrite Z.div_mul by lia.
        reflexivity. }
      assert (Hhalf : 2 ^ (- e) / 2 * 2 ^ (K + e) = 2 ^ K / 2).
      { rewrite Hd2.
        assert (H1 : 2 ^ (- e - 1) * 2 ^ (K + e) = 2 ^ (K - 1)).
        { rewrite <- Z.pow_add_r by lia. f_equal. lia. }
        rewrite H1.
        assert (H2 : 2 ^ K = 2 * 2 ^ (K - 1)).
        { rewrite <- (Z.pow_succ_r 2 (K - 1)) by lia. f_equal. lia. }
        rewrite H2. rewrite Z.mul_comm. rewrite Z.div_mul by lia.
        reflexivity. }
      rewrite HpowK at 1.
      replace (- round_div ((- m) * scale) (2 ^ (- e))
               * (2 ^ (- e) * 2 ^ (K + e)) - m * scale * 2 ^ (K + e))
        with (- (round_div ((- m) * scale) (2 ^ (- e)) * 2 ^ (- e)
                  - (- m) * scale) * 2 ^ (K + e)) by ring.
      rewrite Z.abs_mul.
      rewrite Z.abs_opp.
      rewrite (Z.abs_eq (2 ^ (K + e))) by lia.
      rewrite <- Hhalf.
      apply Z.mul_le_mono_nonneg; [lia | exact Hrd | lia | lia].
Qed.

(* --- list-level conservation --- *)

Definition ledger_exact (d : dyadic) (scale K : Z) : Z :=
  let '(m, e) := d in m * scale * 2 ^ (K + e).

Definition ledger_convert (ds : list dyadic) (scale : Z) : list Z :=
  map (fun d => fp64_to_ledger d scale) ds.

Lemma ledger_convert_conservation : forall ds scale K,
  0 <= K -> 0 < scale ->
  (forall d, In d ds -> - K <= snd d) ->
  Z.abs (zsum (ledger_convert ds scale) * 2 ^ K
         - zsum (map (fun d => ledger_exact d scale K) ds))
  <= Z.of_nat (length ds) * (2 ^ K / 2).
Proof.
  intros ds scale K HK Hs Hexp.
  induction ds as [| [m e] rest IH].
  - simpl. lia.
  - assert (Hhead : zsum (ledger_convert ((m, e) :: rest) scale)
                    = fp64_to_ledger (m, e) scale + zsum (ledger_convert rest scale))
      by reflexivity.
    assert (Hhead2 : zsum (map (fun d => ledger_exact d scale K) ((m, e) :: rest))
                     = m * scale * 2 ^ (K + e)
                       + zsum (map (fun d => ledger_exact d scale K) rest))
      by reflexivity.
    rewrite Hhead, Hhead2.
    change (length ((m, e) :: rest)) with (S (length rest)).
    assert (Hitem : Z.abs (fp64_to_ledger (m, e) scale * 2 ^ K
                          - m * scale * 2 ^ (K + e)) <= 2 ^ K / 2)
      by (apply fp64_to_ledger_error; [lia | lia | apply (Hexp (m, e)); left; reflexivity]).
    assert (HIH : Z.abs (zsum (ledger_convert rest scale) * 2 ^ K
                        - zsum (map (fun d => ledger_exact d scale K) rest))
               <= Z.of_nat (length rest) * (2 ^ K / 2))
      by (apply IH; intros d Hd; apply Hexp; right; exact Hd).
    assert (Hsplit : (fp64_to_ledger (m, e) scale + zsum (ledger_convert rest scale)) * 2 ^ K
                     - (m * scale * 2 ^ (K + e) + zsum (map (fun d => ledger_exact d scale K) rest))
                     = (fp64_to_ledger (m, e) scale * 2 ^ K - m * scale * 2 ^ (K + e))
                       + (zsum (ledger_convert rest scale) * 2 ^ K
                          - zsum (map (fun d => ledger_exact d scale K) rest))) by ring.
    rewrite Hsplit.
    assert (Htri : Z.abs ((fp64_to_ledger (m, e) scale * 2 ^ K - m * scale * 2 ^ (K + e))
                          + (zsum (ledger_convert rest scale) * 2 ^ K
                             - zsum (map (fun d => ledger_exact d scale K) rest)))
                  <= Z.abs (fp64_to_ledger (m, e) scale * 2 ^ K - m * scale * 2 ^ (K + e))
                     + Z.abs (zsum (ledger_convert rest scale) * 2 ^ K
                              - zsum (map (fun d => ledger_exact d scale K) rest)))
      by apply Z.abs_triangle.
    assert (Hmul : (Z.of_nat (length rest) + 1) * (2 ^ K / 2)
                  = Z.of_nat (length rest) * (2 ^ K / 2) + 2 ^ K / 2) by ring.
    rewrite Nat2Z.inj_succ.
    replace (Z.succ (Z.of_nat (length rest))) with (Z.of_nat (length rest) + 1) by lia.
    rewrite Hmul. lia.
Qed.

(* Balanced books stay balanced up to the per-item half-unit
   error: two lists with equal exact totals convert to totals
   whose difference is bounded by the item count times 2^K/2. *)
Lemma balanced_conversion : forall ds1 ds2 scale K,
  0 <= K -> 0 < scale ->
  (forall d, In d (ds1 ++ ds2) -> - K <= snd d) ->
  zsum (map (fun d => ledger_exact d scale K) ds1)
  = zsum (map (fun d => ledger_exact d scale K) ds2) ->
  Z.abs (zsum (ledger_convert ds1 scale) - zsum (ledger_convert ds2 scale)) * 2 ^ K
  <= (Z.of_nat (length ds1) + Z.of_nat (length ds2)) * (2 ^ K / 2).
Proof.
  intros ds1 ds2 scale K HK Hs Hexp Heq.
  assert (H1 : Z.abs (zsum (ledger_convert ds1 scale) * 2 ^ K
                      - zsum (map (fun d => ledger_exact d scale K) ds1))
               <= Z.of_nat (length ds1) * (2 ^ K / 2)).
  { apply ledger_convert_conservation; [lia | lia |].
    intros d Hd. apply Hexp. apply in_or_app. left. exact Hd. }
  assert (H2 : Z.abs (zsum (ledger_convert ds2 scale) * 2 ^ K
                      - zsum (map (fun d => ledger_exact d scale K) ds2))
               <= Z.of_nat (length ds2) * (2 ^ K / 2)).
  { apply ledger_convert_conservation; [lia | lia |].
    intros d Hd. apply Hexp. apply in_or_app. right. exact Hd. }
  assert (Hid : (zsum (ledger_convert ds1 scale) - zsum (ledger_convert ds2 scale)) * 2 ^ K
                = (zsum (ledger_convert ds1 scale) * 2 ^ K
                   - zsum (map (fun d => ledger_exact d scale K) ds1))
                  - (zsum (ledger_convert ds2 scale) * 2 ^ K
                     - zsum (map (fun d => ledger_exact d scale K) ds2)))
    by (rewrite Heq; ring).
  rewrite <- (Z.abs_eq (2 ^ K)) at 1 by (assert (0 < 2 ^ K) by (apply Z.pow_pos_nonneg; lia); lia).
  rewrite <- Z.abs_mul. rewrite Hid.
  replace ((zsum (ledger_convert ds1 scale) * 2 ^ K
            - zsum (map (fun d => ledger_exact d scale K) ds1))
           - (zsum (ledger_convert ds2 scale) * 2 ^ K
              - zsum (map (fun d => ledger_exact d scale K) ds2)))
    with ((zsum (ledger_convert ds1 scale) * 2 ^ K
           - zsum (map (fun d => ledger_exact d scale K) ds1))
          + - (zsum (ledger_convert ds2 scale) * 2 ^ K
               - zsum (map (fun d => ledger_exact d scale K) ds2))) by ring.
  rewrite Z.abs_triangle. rewrite Z.abs_opp.
  assert (Hmul : (Z.of_nat (length ds1) + Z.of_nat (length ds2)) * (2 ^ K / 2)
                = Z.of_nat (length ds1) * (2 ^ K / 2)
                  + Z.of_nat (length ds2) * (2 ^ K / 2)) by ring.
  rewrite Hmul. lia.
Qed.

(* --- FP64-word entry point --- *)

Definition fp64_to_ledger_bytes (bs : list Z) (scale : Z) : option Z :=
  match fp64_decode bs with
  | Some d => Some (fp64_to_ledger d scale)
  | None => None
  end.

Example ledger_one : fp64_to_ledger_bytes [63;240;0;0;0;0;0;0] 100 = Some 100.
Proof. reflexivity. Qed.

(* --- present value (exact integer discounting) --- *)

(* Discount factor p/q with 0 < p <= q. The present value is
   computed recursively: each period's value is discounted once
   more. All cash flows are exact integers. *)
Fixpoint pv (p q : Z) (cfs : list Z) : Z :=
  match cfs with
  | [] => 0
  | cf :: rest => cf + (p * pv p q rest) / q
  end.

Lemma pv_nonneg : forall p q cfs,
  0 < p -> 0 < q ->
  (forall cf, In cf cfs -> 0 <= cf) ->
  0 <= pv p q cfs.
Proof.
  intros p q cfs Hp Hq H. revert H.
  induction cfs as [| cf rest IH]; intros H; simpl.
  - lia.
  - assert (0 <= cf) by (apply H; left; reflexivity).
    assert (0 <= pv p q rest)
      by (apply IH; intros x Hx; apply H; right; exact Hx).
    assert (0 <= (p * pv p q rest) / q) by (apply Z.div_pos; lia).
    lia.
Qed.

(* Discounting never increases the value: the present value is
   at most the undiscounted sum (for non-negative cash flows). *)
Lemma pv_le_sum : forall p q cfs,
  0 < p -> p <= q -> 0 < q ->
  (forall cf, In cf cfs -> 0 <= cf) ->
  pv p q cfs <= zsum cfs.
Proof.
  intros p q cfs Hp Hpq Hq H. revert H.
  induction cfs as [| cf rest IH]; intros H; simpl.
  - lia.
  - assert (Hcf : 0 <= cf) by (apply H; left; reflexivity).
    assert (Hrest : 0 <= pv p q rest).
    { apply pv_nonneg; try assumption.
      intros x Hx. apply H. right. exact Hx. }
    assert (IH' : pv p q rest <= zsum rest).
    { apply IH. intros x Hx. apply H. right. exact Hx. }
    assert (Hdiv : (p * pv p q rest) / q <= pv p q rest).
    { apply Z.div_le_upper_bound; nia. }
    lia.
Qed.

(* --- portfolio variance (non-negativity) --- *)

Definition mean (xs : list Z) : Z :=
  match xs with
  | [] => 0
  | _ => zsum xs / Z.of_nat (length xs)
  end.

Fixpoint sq_dev_sum (m : Z) (xs : list Z) : Z :=
  match xs with
  | [] => 0
  | x :: rest => (x - m) * (x - m) + sq_dev_sum m rest
  end.

Definition variance_num (xs : list Z) : Z := sq_dev_sum (mean xs) xs.

Lemma sq_dev_sum_nonneg : forall m xs, 0 <= sq_dev_sum m xs.
Proof.
  intros m xs. induction xs as [| x rest IH]; simpl.
  - lia.
  - pose proof (Z.square_nonneg (x - m)). lia.
Qed.

Theorem variance_nonneg : forall xs, 0 <= variance_num xs.
Proof.
  intros xs. unfold variance_num. apply sq_dev_sum_nonneg.
Qed.

(* --- exposure constraints --- *)

(* Total exposure is the sum of the positions. If every position
   is at most [cap], the total is at most [n * cap]. *)
Lemma exposure_bound : forall positions cap,
  (forall x, In x positions -> x <= cap) ->
  zsum positions <= Z.of_nat (length positions) * cap.
Proof.
  intros positions cap H. revert H.
  induction positions as [| x rest IH]; intros H.
  - simpl. lia.
  - assert (Hx : x <= cap) by (apply H; left; reflexivity).
    assert (Hrest : zsum rest <= Z.of_nat (length rest) * cap).
    { apply IH. intros y Hy. apply H. right. exact Hy. }
    simpl zsum. simpl length.
    rewrite Nat2Z.inj_succ, Z.mul_succ_l. lia.
Qed.
