(* Phase 11.B — Coq: sovereign financial refinement. *)
(* SPDX-License-Identifier: AGPL-3.0-only *)
(*
   The admitted compiler operations connected to the financial
   theories: ledger conservation, double-entry balance,
   settlement consistency, rounding bounds, present value, and
   portfolio variance. All amounts are exact integers (Z); no
   floating-point value enters exact balance accounting. An
   FP64-to-ledger conversion needs an explicit rounding contract
   (the [round_div] bound below); the conversion itself is an
   open obligation (PH11B-FIN-001). The propositions mirror the
   repo's coq/ theories (LedgerConservation, DoubleEntry,
   Settlement, RoundingBounds, NetPresentValue,
   PortfolioVariance); this file is self-contained and does not
   import them (they are UNCHECKED in the repo), so the
   correspondence is by proposition, not by import.
*)

From Coq Require Import ZArith List Bool Lia.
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
