(* SPDX-License-Identifier: AGPL-3.0-only *)
(* Copyright (C) 2026 AHMADALIPARR *)
(* ExactSMT.v — SMT construction built directly on ExactPropSat.
   Foundation: ExactPropSat (formula, eval, valuations, sat).
   Every decision goes through ExactPropSat.sat; every bitvector
   constraint is bit-blasted into an ExactPropSat formula.
   No independent solver architecture. *)

From Coq Require Import Lists.List Bool.Bool Strings.String Strings.Ascii Arith.PeanoNat.
From Coq Require Import Lia.
From Coq Require Import ZArith.
Import ListNotations.
Require Import ExactPropSat.

(* ================= Layer 1: general satisfiability completeness ================= *)

(* eval depends only on the values of the formula's variables. *)
Lemma eval_ext : forall f v1 v2,
  (forall x, In x (ExactPropSat.variables f) -> ExactPropSat.lookup x v1 = ExactPropSat.lookup x v2) ->
  ExactPropSat.eval v1 f = ExactPropSat.eval v2 f.
Proof.
  induction f as [x|p IH|p IHp q IHq]; intros v1 v2 H; simpl.
  - apply H. left. reflexivity.
  - f_equal. apply IH. intros y Hy. apply H. exact Hy.
  - f_equal.
    + apply IHp. intros y Hy. apply H. apply in_or_app. left. exact Hy.
    + apply IHq. intros y Hy. apply H. apply in_or_app. right. exact Hy.
Qed.

(* The restriction of an env to a variable list is among the enumerated valuations. *)
Lemma valuations_restrict : forall xs v,
  NoDup xs ->
  In (map (fun x => (x, ExactPropSat.lookup x v)) xs) (ExactPropSat.valuations xs).
Proof.
  induction xs as [|x rest IH]; intros v Hnd.
  - simpl. left. reflexivity.
  - apply NoDup_cons_iff in Hnd. destruct Hnd as [Hnin Hnd'].
    simpl. destruct (ExactPropSat.lookup x v) eqn:Ex.
    + apply in_or_app. right. apply in_map. apply IH. exact Hnd'.
    + apply in_or_app. left. apply in_map. apply IH. exact Hnd'.
Qed.

(* Looking up x in the restricted env returns v's value for x. *)
Lemma lookup_restrict : forall xs x v,
  NoDup xs -> In x xs ->
  ExactPropSat.lookup x (map (fun y => (y, ExactPropSat.lookup y v)) xs) = ExactPropSat.lookup x v.
Proof.
  induction xs as [|y rest IH]; intros x v Hnd Hin.
  - simpl in Hin. contradiction.
  - apply NoDup_cons_iff in Hnd. destruct Hnd as [Hnin Hnd'].
    simpl in Hin. destruct Hin as [Heq|Hin].
    + subst y. simpl. rewrite String.eqb_refl. reflexivity.
    + simpl.
      assert (Hne : x <> y).
      { intro Heq. subst x. apply Hnin. exact Hin. }
      rewrite (proj2 (String.eqb_neq x y) Hne).
      apply IH. exact Hnd'. exact Hin.
Qed.

(* sat_iff: the decision procedure is complete in the general sense —
   sat f = true exactly when some valuation satisfies f. *)
Theorem sat_iff : forall f,
  ExactPropSat.sat f = true <-> exists v, ExactPropSat.eval v f = true.
Proof.
  intro f. split.
  - apply ExactPropSat.sat_sound.
  - intros [v Hv].
    apply ExactPropSat.sat_enumeration_iff.
    set (xs := nodup string_dec (ExactPropSat.variables f)).
    exists (map (fun x => (x, ExactPropSat.lookup x v)) xs).
    split.
    + apply valuations_restrict. apply NoDup_nodup.
    + rewrite <- Hv. apply eval_ext. intros y Hy.
      apply lookup_restrict.
      * apply NoDup_nodup.
      * unfold xs. apply nodup_In. exact Hy.
Qed.

(* unsat_iff: sat f = false exactly when no valuation satisfies f. *)
Theorem unsat_iff : forall f,
  ExactPropSat.sat f = false <-> forall v, ExactPropSat.eval v f = false.
Proof.
  intro f. split.
  - intros Hsat v.
    destruct (ExactPropSat.eval v f) eqn:E; [|reflexivity].
    exfalso.
    assert (Htrue : ExactPropSat.sat f = true) by (apply (proj2 (sat_iff f)); exists v; exact E).
    rewrite Hsat in Htrue. discriminate.
  - intros Hall.
    destruct (ExactPropSat.sat f) eqn:E; [|reflexivity].
    exfalso.
    apply ExactPropSat.sat_sound in E. destruct E as [v Hv].
    rewrite (Hall v) in Hv. discriminate.
Qed.

(* ================= Layer 2: typed bitvector expressions ================= *)

Inductive bvexpr : Type :=
| BVVar : string -> nat -> bvexpr
| BVConst : list bool -> bvexpr
| BVAdd : bvexpr -> bvexpr -> bvexpr
| BVSub : bvexpr -> bvexpr -> bvexpr
| BVMul : bvexpr -> bvexpr -> bvexpr
| BVAnd : bvexpr -> bvexpr -> bvexpr
| BVOr  : bvexpr -> bvexpr -> bvexpr
| BVXor : bvexpr -> bvexpr -> bvexpr
| BVNot : bvexpr -> bvexpr
| BVShl : bvexpr -> nat -> bvexpr
| BVShr : bvexpr -> nat -> bvexpr.

Fixpoint bvwidth (e : bvexpr) : nat :=
  match e with
  | BVVar _ w => w
  | BVConst bs => List.length bs
  | BVAdd e1 _ => bvwidth e1
  | BVSub e1 _ => bvwidth e1
  | BVMul e1 _ => bvwidth e1
  | BVAnd e1 _ => bvwidth e1
  | BVOr e1 _ => bvwidth e1
  | BVXor e1 _ => bvwidth e1
  | BVNot e => bvwidth e
  | BVShl e _ => bvwidth e
  | BVShr e _ => bvwidth e
  end.

Fixpoint bv_wf (e : bvexpr) : bool :=
  match e with
  | BVVar _ _ => true
  | BVConst _ => true
  | BVAdd e1 e2 => bv_wf e1 && bv_wf e2 && Nat.eqb (bvwidth e1) (bvwidth e2)
  | BVSub e1 e2 => bv_wf e1 && bv_wf e2 && Nat.eqb (bvwidth e1) (bvwidth e2)
  | BVMul e1 e2 => bv_wf e1 && bv_wf e2 && Nat.eqb (bvwidth e1) (bvwidth e2)
  | BVAnd e1 e2 => bv_wf e1 && bv_wf e2 && Nat.eqb (bvwidth e1) (bvwidth e2)
  | BVOr e1 e2 => bv_wf e1 && bv_wf e2 && Nat.eqb (bvwidth e1) (bvwidth e2)
  | BVXor e1 e2 => bv_wf e1 && bv_wf e2 && Nat.eqb (bvwidth e1) (bvwidth e2)
  | BVNot e => bv_wf e
  | BVShl e _ => bv_wf e
  | BVShr e _ => bv_wf e
  end.

(* --- bit-list helpers (MSB-first) --- *)

Fixpoint map2 {A B C : Type} (f : A -> B -> C) (a : list A) (b : list B) : list C :=
  match a, b with
  | x :: a', y :: b' => f x y :: map2 f a' b'
  | _, _ => []
  end.

(* ripple-carry adder, LSB-first, drops final carry *)
Fixpoint add_lsb (a b : list bool) (c : bool) : list bool :=
  match a, b with
  | x :: a', y :: b' =>
      (xorb (xorb x y) c) :: add_lsb a' b' ((x && y) || (c && (xorb x y)))
  | _, _ => []
  end.

Definition add_bits (a b : list bool) : list bool :=
  rev (add_lsb (rev a) (rev b) false).

(* subtractor, LSB-first: a + ~b + 1, drops final carry *)
Fixpoint sub_lsb (a b : list bool) (c : bool) : list bool :=
  match a, b with
  | x :: a', y :: b' =>
      (xorb (xorb x (negb y)) c) :: sub_lsb a' b' ((x && (negb y)) || (c && (xorb x (negb y))))
  | _, _ => []
  end.

Definition sub_bits (a b : list bool) : list bool :=
  rev (sub_lsb (rev a) (rev b) true).

(* unsigned value, MSB-first *)
Fixpoint bits_to_nat (bs : list bool) : nat :=
  match bs with
  | [] => 0
  | b :: bs' => (if b then 2 ^ List.length bs' else 0) + bits_to_nat bs'
  end.

(* n-bit representation of v mod 2^n, MSB-first *)
Fixpoint nat_to_bits (n : nat) (v : nat) : list bool :=
  match n with
  | 0 => []
  | S n' => nat_to_bits n' (v / 2) ++ [Nat.odd v]
  end.

(* shift-and-add multiply, LSB-first; returns the low n bits of the product.
   Uses add_lsb (same-length, truncating); the caller keeps a long enough. *)
Fixpoint mul_lsb (a b : list bool) (n : nat) {struct b} : list bool :=
  match b with
  | [] => repeat false n
  | y :: b' =>
      match n with
      | 0 => []
      | S n' =>
          let partial := map (fun x => x && y) a in
          let rest := false :: mul_lsb a b' n' in
          add_lsb partial rest false
      end
  end.

Definition mul_bits (a b : list bool) : list bool :=
  rev (mul_lsb (rev a) (rev b) (List.length a)).

Definition shl_bits (bs : list bool) (n : nat) : list bool :=
  firstn (List.length bs) (skipn n bs ++ repeat false n).

Definition shr_bits (bs : list bool) (n : nat) : list bool :=
  firstn (List.length bs) (repeat false n ++ bs).

(* pad with false on the left, or drop leading excess, to reach exactly n bits *)
Definition fit_width (n : nat) (bs : list bool) : list bool :=
  let len := List.length bs in
  if len <=? n then repeat false (n - len) ++ bs
  else skipn (len - n) bs.

Definition bvenv := list (string * list bool).

Fixpoint bvlookup (x : string) (v : bvenv) : list bool :=
  match v with
  | [] => []
  | (y, bs) :: rest => if String.eqb x y then bs else bvlookup x rest
  end.

Fixpoint bveval (v : bvenv) (e : bvexpr) : list bool :=
  match e with
  | BVVar x w => fit_width w (bvlookup x v)
  | BVConst bs => bs
  | BVAdd e1 e2 => add_bits (bveval v e1) (bveval v e2)
  | BVSub e1 e2 => sub_bits (bveval v e1) (bveval v e2)
  | BVMul e1 e2 => mul_bits (bveval v e1) (bveval v e2)
  | BVAnd e1 e2 => map2 andb (bveval v e1) (bveval v e2)
  | BVOr e1 e2 => map2 orb (bveval v e1) (bveval v e2)
  | BVXor e1 e2 => map2 xorb (bveval v e1) (bveval v e2)
  | BVNot e => map negb (bveval v e)
  | BVShl e n => shl_bits (bveval v e) n
  | BVShr e n => shr_bits (bveval v e) n
  end.

(* --- List.length lemmas --- *)

Lemma map2_length : forall (A B C : Type) (f : A -> B -> C) (a : list A) (b : list B),
  List.length (map2 f a b) = Nat.min (List.length a) (List.length b).
Proof.
  intros A B C f a b. revert b. induction a as [|x a' IHa]; intros b; destruct b as [|y b']; simpl; auto.
Qed.

Lemma add_lsb_length : forall a b c,
  List.length (add_lsb a b c) = Nat.min (List.length a) (List.length b).
Proof.
  induction a as [|x a' IHa]; intros b c; destruct b as [|y b']; simpl; auto.
Qed.

Lemma sub_lsb_length : forall a b c,
  List.length (sub_lsb a b c) = Nat.min (List.length a) (List.length b).
Proof.
  induction a as [|x a' IHa]; intros b c; destruct b as [|y b']; simpl; auto.
Qed.

Lemma mul_lsb_length : forall a b n,
  n <= List.length a -> List.length b <= n -> List.length (mul_lsb a b n) = n.
Proof.
  intros a b. revert a. induction b as [|y b' IH]; intros a n Ha Hb.
  - simpl. apply repeat_length.
  - destruct n as [|n']; simpl.
    + reflexivity.
    + simpl in Hb. assert (Hlen : List.length (mul_lsb a b' n') = n').
      { apply (IH a n'); lia. }
      rewrite add_lsb_length, map_length. simpl. rewrite Hlen. lia.
Qed.

Lemma mul_bits_length : forall a b,
  List.length a = List.length b -> List.length (mul_bits a b) = List.length a.
Proof.
  intros a b Hab. unfold mul_bits.
  rewrite rev_length. apply mul_lsb_length.
  - rewrite rev_length. lia.
  - rewrite !rev_length. lia.
Qed.

Lemma nat_to_bits_length : forall n v, List.length (nat_to_bits n v) = n.
Proof.
  induction n as [|n' IH]; intros v.
  - reflexivity.
  - simpl. rewrite app_length, IH. simpl. lia.
Qed.

Lemma fit_width_length : forall n bs, List.length (fit_width n bs) = n.
Proof.
  intros n bs. unfold fit_width.
  destruct (Nat.leb_spec (List.length bs) n) as [Hle|Hgt].
  - rewrite app_length, repeat_length. lia.
  - rewrite skipn_length. lia.
Qed.

Lemma shl_bits_length : forall bs n, List.length (shl_bits bs n) = List.length bs.
Proof.
  intros bs n. unfold shl_bits.
  rewrite firstn_length, app_length, skipn_length, repeat_length. lia.
Qed.

Lemma shr_bits_length : forall bs n, List.length (shr_bits bs n) = List.length bs.
Proof.
  intros bs n. unfold shr_bits.
  rewrite firstn_length, app_length, repeat_length. lia.
Qed.

Lemma bveval_length : forall v e, bv_wf e = true -> List.length (bveval v e) = bvwidth e.
Proof.
  intros v e. induction e as [x w|bs|e1 IH1 e2 IH2|e1 IH1 e2 IH2|e1 IH1 e2 IH2
    |e1 IH1 e2 IH2|e1 IH1 e2 IH2|e1 IH1 e2 IH2|e IH|e IH n|e IH n]; intros Hwf; simpl in *.
  - apply fit_width_length.
  - reflexivity.
  - (* Add *) apply andb_true_iff in Hwf. destruct Hwf as [H12 Heq].
    apply andb_true_iff in H12. destruct H12 as [H1 H2].
    apply Nat.eqb_eq in Heq. unfold add_bits.
    rewrite rev_length, add_lsb_length, !rev_length.
    rewrite (IH1 H1), (IH2 H2), Heq. apply Nat.min_id.
  - (* Sub *) apply andb_true_iff in Hwf. destruct Hwf as [H12 Heq].
    apply andb_true_iff in H12. destruct H12 as [H1 H2].
    apply Nat.eqb_eq in Heq. unfold sub_bits.
    rewrite rev_length, sub_lsb_length, !rev_length.
    rewrite (IH1 H1), (IH2 H2), Heq. apply Nat.min_id.
  - (* Mul *) apply andb_true_iff in Hwf. destruct Hwf as [H12 Heq].
    apply andb_true_iff in H12. destruct H12 as [H1 H2].
    apply Nat.eqb_eq in Heq.
    rewrite mul_bits_length.
    + apply IH1. exact H1.
    + rewrite (IH1 H1), (IH2 H2). exact Heq.
  - (* And *) apply andb_true_iff in Hwf. destruct Hwf as [H12 Heq].
    apply andb_true_iff in H12. destruct H12 as [H1 H2].
    apply Nat.eqb_eq in Heq.
    rewrite map2_length, (IH1 H1), (IH2 H2), Heq. apply Nat.min_id.
  - (* Or *) apply andb_true_iff in Hwf. destruct Hwf as [H12 Heq].
    apply andb_true_iff in H12. destruct H12 as [H1 H2].
    apply Nat.eqb_eq in Heq.
    rewrite map2_length, (IH1 H1), (IH2 H2), Heq. apply Nat.min_id.
  - (* Xor *) apply andb_true_iff in Hwf. destruct Hwf as [H12 Heq].
    apply andb_true_iff in H12. destruct H12 as [H1 H2].
    apply Nat.eqb_eq in Heq.
    rewrite map2_length, (IH1 H1), (IH2 H2), Heq. apply Nat.min_id.
  - (* Not *) rewrite map_length. apply IH. exact Hwf.
  - (* Shl *) rewrite shl_bits_length. apply IH. exact Hwf.
  - (* Shr *) rewrite shr_bits_length. apply IH. exact Hwf.
Qed.

(* ================= Layer 3: formula combinators and NAND lowering ================= *)

Definition fnot (p : ExactPropSat.formula) : ExactPropSat.formula := ExactPropSat.Not p.
Definition fand (p q : ExactPropSat.formula) : ExactPropSat.formula := ExactPropSat.And p q.
Definition for_ (p q : ExactPropSat.formula) : ExactPropSat.formula :=
  ExactPropSat.Not (ExactPropSat.And (ExactPropSat.Not p) (ExactPropSat.Not q)).
Definition fxor (p q : ExactPropSat.formula) : ExactPropSat.formula :=
  ExactPropSat.And (for_ p q) (ExactPropSat.Not (fand p q)).
Definition fnand (p q : ExactPropSat.formula) : ExactPropSat.formula :=
  ExactPropSat.Not (ExactPropSat.And p q).
Definition true_f : ExactPropSat.formula :=
  ExactPropSat.Not (ExactPropSat.And (ExactPropSat.Atom "ff") (ExactPropSat.Not (ExactPropSat.Atom "ff"))).
Definition false_f : ExactPropSat.formula :=
  ExactPropSat.And (ExactPropSat.Atom "ff") (ExactPropSat.Not (ExactPropSat.Atom "ff")).

Lemma eval_fnot : forall v p, ExactPropSat.eval v (fnot p) = negb (ExactPropSat.eval v p).
Proof. reflexivity. Qed.
Lemma eval_fand : forall v p q, ExactPropSat.eval v (fand p q) = andb (ExactPropSat.eval v p) (ExactPropSat.eval v q).
Proof. reflexivity. Qed.
Lemma eval_for_ : forall v p q, ExactPropSat.eval v (for_ p q) = orb (ExactPropSat.eval v p) (ExactPropSat.eval v q).
Proof. intros v p q. unfold for_. simpl. destruct (ExactPropSat.eval v p), (ExactPropSat.eval v q); reflexivity. Qed.
Lemma eval_fxor : forall v p q, ExactPropSat.eval v (fxor p q) = xorb (ExactPropSat.eval v p) (ExactPropSat.eval v q).
Proof. intros v p q. unfold fxor, for_, fand. simpl. destruct (ExactPropSat.eval v p), (ExactPropSat.eval v q); reflexivity. Qed.
Lemma eval_fnand : forall v p q, ExactPropSat.eval v (fnand p q) = negb (andb (ExactPropSat.eval v p) (ExactPropSat.eval v q)).
Proof. reflexivity. Qed.
Lemma eval_true_f : forall v, ExactPropSat.eval v true_f = true.
Proof. intro v. unfold true_f. simpl. destruct (ExactPropSat.lookup "ff" v); reflexivity. Qed.
Lemma eval_false_f : forall v, ExactPropSat.eval v false_f = false.
Proof. intro v. unfold false_f. simpl. destruct (ExactPropSat.lookup "ff" v); reflexivity. Qed.

(* nand_lowering_correspondence: every gate is built from NAND (via And/Not)
   and evaluates to the correct Boolean operation. *)
Theorem nand_lowering_correspondence : forall (v : ExactPropSat.env) (p q : ExactPropSat.formula),
  ExactPropSat.eval v (fnot p) = negb (ExactPropSat.eval v p) /\
  ExactPropSat.eval v (fand p q) = andb (ExactPropSat.eval v p) (ExactPropSat.eval v q) /\
  ExactPropSat.eval v (for_ p q) = orb (ExactPropSat.eval v p) (ExactPropSat.eval v q) /\
  ExactPropSat.eval v (fxor p q) = xorb (ExactPropSat.eval v p) (ExactPropSat.eval v q) /\
  ExactPropSat.eval v (fnand p q) = negb (andb (ExactPropSat.eval v p) (ExactPropSat.eval v q)).
Proof.
  intros v p q.
  split; [apply eval_fnot|].
  split; [apply eval_fand|].
  split; [apply eval_for_|].
  split; [apply eval_fxor|].
  apply eval_fnand.
Qed.

(* --- bit atoms: one Boolean atom per bit of each bitvector variable --- *)

Fixpoint unary (n : nat) : string :=
  match n with
  | 0 => ""%string
  | S n' => String "1"%char (unary n')
  end.

Definition bit_atom (x : string) (i : nat) : string :=
  (x ++ "#" ++ unary i)%string.

Lemma unary_length : forall n, String.length (unary n) = n.
Proof. induction n as [|n' IH]; simpl; [reflexivity | rewrite IH; reflexivity]. Qed.

(* A string contains no '#' character. *)
Fixpoint no_hash (s : string) : Prop :=
  match s with
  | ""%string => True
  | String a rest => a <> "#"%char /\ no_hash rest
  end.

(* Splitting a string at its first '#': if neither side contains '#', the split is unique. *)
Lemma split_hash : forall (x y s1 s2 : string),
  no_hash x -> no_hash y ->
  (x ++ "#" ++ s1)%string = (y ++ "#" ++ s2)%string ->
  x = y /\ s1 = s2.
Proof.
  induction x as [|a x' IHx]; intros y s1 s2 Hx Hy Heq; destruct y as [|b y'].
  - simpl in Heq. split; [reflexivity|].
    injection Heq as Heq2. exact Heq2.
  - simpl in Heq. injection Heq as Heq1 _.
    exfalso. simpl in Hy. destruct Hy as [Hne _]. apply Hne. symmetry. exact Heq1.
  - simpl in Heq. injection Heq as Heq1 _.
    exfalso. simpl in Hx. destruct Hx as [Hne _]. apply Hne. exact Heq1.
  - simpl in Heq. injection Heq as Heq1 Heq2.
    simpl in Hx. destruct Hx as [_ Hx'].
    simpl in Hy. destruct Hy as [_ Hy'].
    destruct (IHx y' s1 s2 Hx' Hy' Heq2) as [E1 E2].
    subst b. split; [f_equal; exact E1 | exact E2].
Qed.

Lemma bit_atom_inj : forall x y i j,
  no_hash x -> no_hash y ->
  bit_atom x i = bit_atom y j -> x = y /\ i = j.
Proof.
  intros x y i j Hx Hy Heq. unfold bit_atom in Heq.
  destruct (split_hash x y (unary i) (unary j) Hx Hy Heq) as [E1 E2].
  split; [exact E1|].
  apply (f_equal String.length) in E2.
  rewrite !unary_length in E2. exact E2.
Qed.

(* ================= Layer 4: NAND bit-blasting ================= *)

(* Boolean env encoding a bitvector env: each bit gets its own atom. *)
Definition block_from (x : string) (bs : list bool) (start : nat) : ExactPropSat.env :=
  map (fun j => (bit_atom x (start + j), nth j bs false)) (seq 0 (List.length bs)).

Definition to_env (bv : bvenv) : ExactPropSat.env :=
  flat_map (fun '(x, bs) => block_from x bs 0) bv.

Definition env_keys (v : ExactPropSat.env) : list string := map fst v.

Lemma lookup_app : forall x l1 l2,
  ~ In x (env_keys l1) -> ExactPropSat.lookup x (l1 ++ l2) = ExactPropSat.lookup x l2.
Proof.
  intros x l1 l2 H. induction l1 as [|(y,b) l1' IH]; simpl in *.
  - reflexivity.
  - assert (Hne : x <> y) by (intro Heq; apply H; left; symmetry; exact Heq).
    rewrite (proj2 (String.eqb_neq x y) Hne).
    apply IH. intro Hin. apply H. right. exact Hin.
Qed.

Lemma seq_S_map : forall start n, seq (S start) n = map S (seq start n).
Proof.
  intros start n. revert start. induction n as [|n' IH]; intros start; simpl; auto.
  rewrite IH. reflexivity.
Qed.

Lemma block_from_cons : forall x b bs start,
  block_from x (b :: bs) start = (bit_atom x start, b) :: block_from x bs (S start).
Proof.
  intros x b bs start. unfold block_from. simpl.
  rewrite seq_S_map. rewrite map_map.
  f_equal.
  - rewrite Nat.add_0_r. reflexivity.
  - apply map_ext. intros j. f_equal.
    + rewrite Nat.add_succ_r. reflexivity.
Qed.

Lemma lookup_block_from : forall x bs start i,
  no_hash x ->
  i < List.length bs ->
  ExactPropSat.lookup (bit_atom x (start + i)) (block_from x bs start) = nth i bs false.
Proof.
  intros x bs start i Hx Hi. revert start i Hi.
  induction bs as [|b bs' IH]; intros start i Hi; simpl in Hi.
  - lia.
  - rewrite block_from_cons. simpl.
    destruct i as [|i'].
    + rewrite Nat.add_0_r. rewrite String.eqb_refl. reflexivity.
    + assert (Hne : bit_atom x (start + S i') <> bit_atom x start).
      { intro Heq. apply bit_atom_inj in Heq; [|exact Hx|exact Hx].
        destruct Heq as [_ Heq2]. lia. }
      rewrite (proj2 (String.eqb_neq _ _) Hne).
      rewrite Nat.add_succ_r.
      apply (IH (S start) i'). lia.
Qed.

(* The keys of a block are exactly the bit atoms for that variable. *)
Lemma block_from_keys : forall x bs start,
  env_keys (block_from x bs start) = map (fun j => bit_atom x (start + j)) (seq 0 (List.length bs)).
Proof.
  intros x bs start. unfold env_keys, block_from.
  rewrite map_map. reflexivity.
Qed.

Lemma bit_atom_not_in_block : forall x y bs i j,
  no_hash x -> no_hash y -> x <> y ->
  ~ In (bit_atom x i) (env_keys (block_from y bs j)).
Proof.
  intros x y bs i j Hx Hy Hne Hin.
  rewrite block_from_keys in Hin.
  apply in_map_iff in Hin. destruct Hin as [k [Hk HkIn]].
  apply bit_atom_inj in Hk; [|exact Hy|exact Hx].
  destruct Hk as [Hxy _]. apply Hne. symmetry. exact Hxy.
Qed.

Lemma to_env_cons : forall y bs rest,
  to_env ((y, bs) :: rest) = block_from y bs 0 ++ to_env rest.
Proof. reflexivity. Qed.

Lemma lookup_app_in : forall x l1 l2,
  In x (env_keys l1) -> ExactPropSat.lookup x (l1 ++ l2) = ExactPropSat.lookup x l1.
Proof.
  intros x l1 l2 H. induction l1 as [|(y,b) l1' IH]; simpl in *.
  - contradiction.
  - destruct (String.eqb x y) eqn:E.
    + reflexivity.
    + apply IH. destruct H as [Heq|Hin].
      * exfalso. subst y. rewrite String.eqb_refl in E. discriminate.
      * exact Hin.
Qed.

(* Main lookup lemma: the Boolean env encodes the bitvector env. *)
Lemma lookup_to_env : forall bv x i,
  NoDup (map fst bv) ->
  (forall y, In y (map fst bv) -> no_hash y) ->
  no_hash x ->
  i < List.length (bvlookup x bv) ->
  ExactPropSat.lookup (bit_atom x i) (to_env bv) = nth i (bvlookup x bv) false.
Proof.
  intros bv. induction bv as [|(y, bs) rest IH]; intros x i Hnd Hnh Hnx Hi.
  - simpl in Hi. destruct i; simpl in Hi; [lia|lia].
  - rewrite to_env_cons.
    destruct (String.eqb y x) eqn:Eyx.
    + (* y = x: the answer is in this block *)
      apply String.eqb_eq in Eyx. subst y.
      assert (Hlookup : bvlookup x ((x, bs) :: rest) = bs).
      { simpl. rewrite String.eqb_refl. reflexivity. }
      rewrite Hlookup in Hi. rewrite Hlookup.
      rewrite (lookup_app_in (bit_atom x i)).
      * replace (bit_atom x i) with (bit_atom x (0 + i)) by (rewrite Nat.add_0_l; reflexivity).
        rewrite (lookup_block_from x bs 0 i).
        -- reflexivity.
        -- exact Hnx.
        -- exact Hi.
      * rewrite block_from_keys.
        replace (bit_atom x i) with (bit_atom x (0 + i)) by (rewrite Nat.add_0_l; reflexivity).
        apply in_map. apply in_seq. lia.
    + (* y <> x: skip this block, recurse *)
      apply String.eqb_neq in Eyx.
      assert (Hne : x <> y) by (intro Heq; apply Eyx; symmetry; exact Heq).
      assert (Hlookup : bvlookup x ((y, bs) :: rest) = bvlookup x rest).
      { simpl. rewrite (proj2 (String.eqb_neq x y) Hne). reflexivity. }
      rewrite Hlookup in Hi. rewrite Hlookup.
      rewrite (lookup_app (bit_atom x i)).
      * apply IH.
        -- apply NoDup_cons_iff in Hnd. destruct Hnd as [_ Hnd']. exact Hnd'.
        -- intros z Hz. apply Hnh. right. exact Hz.
        -- exact Hnx.
        -- exact Hi.
      * apply bit_atom_not_in_block.
        -- exact Hnx.
        -- apply Hnh. left. reflexivity.
        -- exact Hne.
Qed.

(* --- formula-level circuits (mirror the bool ones) --- *)

Fixpoint add_f (a b : list ExactPropSat.formula) (c : ExactPropSat.formula) : list ExactPropSat.formula :=
  match a, b with
  | x :: a', y :: b' =>
      fxor (fxor x y) c :: add_f a' b' (for_ (fand x y) (fand c (fxor x y)))
  | _, _ => []
  end.

Fixpoint sub_f (a b : list ExactPropSat.formula) (c : ExactPropSat.formula) : list ExactPropSat.formula :=
  match a, b with
  | x :: a', y :: b' =>
      fxor (fxor x (fnot y)) c :: sub_f a' b' (for_ (fand x (fnot y)) (fand c (fxor x (fnot y))))
  | _, _ => []
  end.

Fixpoint mul_f (a b : list ExactPropSat.formula) (n : nat) {struct b} : list ExactPropSat.formula :=
  match b with
  | [] => map (fun _ => false_f) (seq 0 n)
  | y :: b' =>
      match n with
      | 0 => []
      | S n' =>
          let partial := map (fun x => fand x y) a in
          let rest := false_f :: mul_f a b' n' in
          add_f partial rest false_f
      end
  end.

Fixpoint blast_bits (e : bvexpr) : list ExactPropSat.formula :=
  match e with
  | BVVar x w => map (fun i => ExactPropSat.Atom (bit_atom x i)) (seq 0 w)
  | BVConst bs => map (fun b : bool => if b then true_f else false_f) bs
  | BVAdd e1 e2 => rev (add_f (rev (blast_bits e1)) (rev (blast_bits e2)) false_f)
  | BVSub e1 e2 => rev (sub_f (rev (blast_bits e1)) (rev (blast_bits e2)) true_f)
  | BVMul e1 e2 => rev (mul_f (rev (blast_bits e1)) (rev (blast_bits e2)) (bvwidth e1))
  | BVAnd e1 e2 => map2 fand (blast_bits e1) (blast_bits e2)
  | BVOr e1 e2 => map2 for_ (blast_bits e1) (blast_bits e2)
  | BVXor e1 e2 => map2 fxor (blast_bits e1) (blast_bits e2)
  | BVNot e => map fnot (blast_bits e)
  | BVShl e n => firstn (bvwidth e) (skipn n (blast_bits e) ++ repeat false_f n)
  | BVShr e n => firstn (bvwidth e) (repeat false_f n ++ blast_bits e)
  end.

(* --- evaluation of the formula circuits matches the bool circuits --- *)

Lemma map_eval_add_f : forall env fa fb fc,
  map (ExactPropSat.eval env) (add_f fa fb fc)
  = add_lsb (map (ExactPropSat.eval env) fa) (map (ExactPropSat.eval env) fb) (ExactPropSat.eval env fc).
Proof.
  intros env fa fb fc. revert fb fc.
  induction fa as [|x fa' IH]; intros fb fc; destruct fb as [|y fb']; cbn [add_f add_lsb map]; auto.
  f_equal.
  - rewrite !eval_fxor. reflexivity.
  - rewrite (IH fb' (for_ (fand x y) (fand fc (fxor x y)))).
    rewrite eval_for_, !eval_fand, !eval_fxor.
    reflexivity.
Qed.

Lemma map_eval_sub_f : forall env fa fb fc,
  map (ExactPropSat.eval env) (sub_f fa fb fc)
  = sub_lsb (map (ExactPropSat.eval env) fa) (map (ExactPropSat.eval env) fb) (ExactPropSat.eval env fc).
Proof.
  intros env fa fb fc. revert fb fc.
  induction fa as [|x fa' IH]; intros fb fc; destruct fb as [|y fb']; cbn [sub_f sub_lsb map]; auto.
  f_equal.
  - rewrite !eval_fxor, !eval_fnot. reflexivity.
  - rewrite (IH fb' (for_ (fand x (fnot y)) (fand fc (fxor x (fnot y))))).
    rewrite eval_for_, !eval_fand, !eval_fxor, !eval_fnot.
    reflexivity.
Qed.

Lemma map_const_seq : forall (A : Type) (x : A) start n,
  map (fun _ : nat => x) (seq start n) = repeat x n.
Proof.
  intros A x start n. revert start. induction n as [|n' IH]; intros start; simpl; auto.
  rewrite (IH (S start)). reflexivity.
Qed.

Lemma map_const_repeat : forall (A : Type) (x : A) n,
  map (fun _ : nat => x) (seq 0 n) = repeat x n.
Proof.
  intros A x n. apply map_const_seq.
Qed.

Lemma map_eval_mul_f : forall env fa fb n,
  map (ExactPropSat.eval env) (mul_f fa fb n)
  = mul_lsb (map (ExactPropSat.eval env) fa) (map (ExactPropSat.eval env) fb) n.
Proof.
  intros env fa fb n. revert fa n.
  induction fb as [|y fb' IH]; intros fa n.
  - destruct n as [|n'].
    + reflexivity.
    + cbn [mul_f mul_lsb].
      rewrite map_map. rewrite eval_false_f. apply map_const_repeat.
  - destruct n as [|n'].
    + reflexivity.
    + cbn [mul_f mul_lsb map].
      rewrite map_eval_add_f.
      f_equal.
      * rewrite !map_map. apply map_ext. intros x. apply eval_fand.
      * cbn [map]. f_equal.
        -- apply eval_false_f.
        -- apply IH.
      * apply eval_false_f.
Qed.

(* --- bit-atom evaluation matches fit_width under exact width --- *)

Lemma map_nth_seq_length : forall bs w,
  List.length bs = w ->
  map (fun i => nth i bs false) (seq 0 w) = bs.
Proof.
  intros bs. induction bs as [|b bs' IH]; intros w Hw.
  - simpl in Hw. subst w. reflexivity.
  - simpl in Hw. destruct w as [|w']; [discriminate|].
    cbn [seq map]. f_equal.
    rewrite seq_S_map, map_map.
    change (map (fun x => nth (S x) (b :: bs') false) (seq 0 w')) with
      (map (fun x => nth x bs' false) (seq 0 w')).
    apply IH. simpl in Hw. lia.
Qed.

Lemma map_nth_seq_fit_width : forall bs w,
  List.length bs = w ->
  map (fun i => nth i bs false) (seq 0 w) = fit_width w bs.
Proof.
  intros bs w Hw. rewrite map_nth_seq_length by exact Hw.
  unfold fit_width. rewrite Hw.
  rewrite Nat.sub_diag, Nat.leb_refl. reflexivity.
Qed.

(* --- variables of a bitvector expression --- *)

Fixpoint bv_vars (e : bvexpr) : list (string * nat) :=
  match e with
  | BVVar x w => [(x, w)]
  | BVConst _ => []
  | BVAdd e1 e2 | BVSub e1 e2 | BVMul e1 e2
  | BVAnd e1 e2 | BVOr e1 e2 | BVXor e1 e2 => bv_vars e1 ++ bv_vars e2
  | BVNot e => bv_vars e
  | BVShl e _ | BVShr e _ => bv_vars e
  end.

Lemma bv_vars_add : forall e1 e2 x w,
  In (x, w) (bv_vars e1) -> In (x, w) (bv_vars (BVAdd e1 e2)).
Proof. intros e1 e2 x w H. simpl. apply in_or_app. left. exact H. Qed.

Lemma eval_atom : forall env s,
  ExactPropSat.eval env (ExactPropSat.Atom s) = ExactPropSat.lookup s env.
Proof. intros env s. reflexivity. Qed.

Lemma map_eval_blast_var : forall bv x w,
  NoDup (map fst bv) ->
  (forall y, In y (map fst bv) -> no_hash y) ->
  no_hash x ->
  List.length (bvlookup x bv) = w ->
  map (ExactPropSat.eval (to_env bv)) (blast_bits (BVVar x w)) = bveval bv (BVVar x w).
Proof.
  intros bv x w Hnd Hnh Hnx Hlen.
  simpl. rewrite map_map.
  assert (Hmap : map (fun i => ExactPropSat.eval (to_env bv) (ExactPropSat.Atom (bit_atom x i))) (seq 0 w)
                 = map (fun i => nth i (bvlookup x bv) false) (seq 0 w)).
  { apply map_ext_in. intros i Hi. apply in_seq in Hi.
    rewrite eval_atom. apply lookup_to_env; auto. lia. }
  rewrite Hmap. apply map_nth_seq_fit_width. exact Hlen.
Qed.

(* --- map over map2 / map for the bitwise blast --- *)

Lemma map_eval_map2_fand : forall env fa fb,
  map (ExactPropSat.eval env) (map2 fand fa fb)
  = map2 andb (map (ExactPropSat.eval env) fa) (map (ExactPropSat.eval env) fb).
Proof.
  intros env fa fb. revert fb. induction fa as [|x fa' IH]; intros fb; destruct fb as [|y fb']; simpl; auto.
  f_equal. apply IH.
Qed.

Lemma map_eval_map2_for : forall env fa fb,
  map (ExactPropSat.eval env) (map2 for_ fa fb)
  = map2 orb (map (ExactPropSat.eval env) fa) (map (ExactPropSat.eval env) fb).
Proof.
  intros env fa fb. revert fb. induction fa as [|x fa' IH]; intros fb; destruct fb as [|y fb']; cbn [map2 map]; auto.
  f_equal.
  - rewrite eval_for_. reflexivity.
  - apply IH.
Qed.

Lemma map_eval_map2_fxor : forall env fa fb,
  map (ExactPropSat.eval env) (map2 fxor fa fb)
  = map2 xorb (map (ExactPropSat.eval env) fa) (map (ExactPropSat.eval env) fb).
Proof.
  intros env fa fb. revert fb. induction fa as [|x fa' IH]; intros fb; destruct fb as [|y fb']; cbn [map2 map]; auto.
  f_equal.
  - rewrite eval_fxor. reflexivity.
  - apply IH.
Qed.

Lemma map_eval_map_fnot : forall env fa,
  map (ExactPropSat.eval env) (map fnot fa)
  = map negb (map (ExactPropSat.eval env) fa).
Proof.
  intros env fa. induction fa as [|x fa' IH]; simpl; auto.
  f_equal. apply IH.
Qed.

Lemma map_eval_firstn : forall env n fa,
  map (ExactPropSat.eval env) (firstn n fa) = firstn n (map (ExactPropSat.eval env) fa).
Proof.
  intros env n fa. revert fa. induction n as [|n' IH]; intros fa; destruct fa as [|x fa']; simpl; auto.
  f_equal. apply IH.
Qed.

Lemma map_eval_skipn : forall env n fa,
  map (ExactPropSat.eval env) (skipn n fa) = skipn n (map (ExactPropSat.eval env) fa).
Proof.
  intros env n fa. revert fa. induction n as [|n' IH]; intros fa; destruct fa as [|x fa']; simpl; auto.
Qed.

Lemma map_eval_app : forall env fa fb,
  map (ExactPropSat.eval env) (fa ++ fb) = map (ExactPropSat.eval env) fa ++ map (ExactPropSat.eval env) fb.
Proof. intros env fa fb. apply map_app. Qed.

Lemma map_eval_repeat_false : forall env n,
  map (ExactPropSat.eval env) (repeat false_f n) = repeat false n.
Proof.
  intros env n. induction n as [|n' IH]; simpl; auto.
  f_equal.
  - destruct (ExactPropSat.lookup "ff" env); reflexivity.
  - apply IH.
Qed.

Lemma map_eval_const : forall env bs,
  map (ExactPropSat.eval env) (map (fun b : bool => if b then true_f else false_f) bs) = bs.
Proof.
  intros env bs. induction bs as [|b bs' IH]; cbn [map]; auto.
  destruct b.
  - rewrite eval_true_f. rewrite IH. reflexivity.
  - rewrite eval_false_f. rewrite IH. reflexivity.
Qed.

(* --- the blast is correct: evaluating the blasted formulas gives the bitvector value --- *)

Lemma blast_correct : forall e bv,
  bv_wf e = true ->
  NoDup (map fst bv) ->
  (forall y, In y (map fst bv) -> no_hash y) ->
  (forall x w, In (x, w) (bv_vars e) -> no_hash x /\ List.length (bvlookup x bv) = w) ->
  map (ExactPropSat.eval (to_env bv)) (blast_bits e) = bveval bv e.
Proof.
  intros e. induction e as [x w|bs|e1 IH1 e2 IH2|e1 IH1 e2 IH2|e1 IH1 e2 IH2
    |e1 IH1 e2 IH2|e1 IH1 e2 IH2|e1 IH1 e2 IH2|e IH|e IH n|e IH n];
    intros bv Hwf Hnd Hnh Hvar.
  - (* Var *)
    assert (Hin : In (x, w) (bv_vars (BVVar x w))) by (simpl; auto).
    destruct (Hvar x w Hin) as [Hnx Hlen].
    apply map_eval_blast_var; auto.
  - (* Const *)
    cbn [blast_bits bveval]. apply map_eval_const.
  - (* Add *)
    assert (H12 : bv_wf e1 = true /\ bv_wf e2 = true).
    { simpl in Hwf. apply andb_true_iff in Hwf. destruct Hwf as [H12 _].
      apply andb_true_iff in H12. exact H12. }
    destruct H12 as [Hwf1 Hwf2].
    assert (Hvar1 : forall x w, In (x, w) (bv_vars e1) -> no_hash x /\ List.length (bvlookup x bv) = w).
    { intros x0 w0 Hin. apply Hvar. simpl. apply in_or_app. left. exact Hin. }
    assert (Hvar2 : forall x w, In (x, w) (bv_vars e2) -> no_hash x /\ List.length (bvlookup x bv) = w).
    { intros x0 w0 Hin. apply Hvar. simpl. apply in_or_app. right. exact Hin. }
    cbn [blast_bits bveval].
    rewrite map_rev, map_eval_add_f.
    rewrite map_rev, map_rev.
    rewrite eval_false_f.
    rewrite (IH1 bv Hwf1 Hnd Hnh Hvar1), (IH2 bv Hwf2 Hnd Hnh Hvar2).
    reflexivity.
  - (* Sub *)
    assert (H12 : bv_wf e1 = true /\ bv_wf e2 = true).
    { simpl in Hwf. apply andb_true_iff in Hwf. destruct Hwf as [H12 _].
      apply andb_true_iff in H12. exact H12. }
    destruct H12 as [Hwf1 Hwf2].
    assert (Hvar1 : forall x w, In (x, w) (bv_vars e1) -> no_hash x /\ List.length (bvlookup x bv) = w).
    { intros x0 w0 Hin. apply Hvar. simpl. apply in_or_app. left. exact Hin. }
    assert (Hvar2 : forall x w, In (x, w) (bv_vars e2) -> no_hash x /\ List.length (bvlookup x bv) = w).
    { intros x0 w0 Hin. apply Hvar. simpl. apply in_or_app. right. exact Hin. }
    cbn [blast_bits bveval].
    rewrite map_rev, map_eval_sub_f.
    rewrite map_rev, map_rev.
    rewrite eval_true_f.
    rewrite (IH1 bv Hwf1 Hnd Hnh Hvar1), (IH2 bv Hwf2 Hnd Hnh Hvar2).
    reflexivity.
  - (* Mul *)
    assert (H12 : bv_wf e1 = true /\ bv_wf e2 = true).
    { simpl in Hwf. apply andb_true_iff in Hwf. destruct Hwf as [H12 _].
      apply andb_true_iff in H12. exact H12. }
    destruct H12 as [Hwf1 Hwf2].
    assert (Hvar1 : forall x w, In (x, w) (bv_vars e1) -> no_hash x /\ List.length (bvlookup x bv) = w).
    { intros x0 w0 Hin. apply Hvar. simpl. apply in_or_app. left. exact Hin. }
    assert (Hvar2 : forall x w, In (x, w) (bv_vars e2) -> no_hash x /\ List.length (bvlookup x bv) = w).
    { intros x0 w0 Hin. apply Hvar. simpl. apply in_or_app. right. exact Hin. }
    cbn [blast_bits bveval].
    rewrite map_rev, map_eval_mul_f.
    rewrite map_rev, map_rev.
    rewrite (IH1 bv Hwf1 Hnd Hnh Hvar1), (IH2 bv Hwf2 Hnd Hnh Hvar2).
    unfold mul_bits. rewrite (bveval_length bv e1 Hwf1). reflexivity.
  - (* And *)
    assert (H12 : bv_wf e1 = true /\ bv_wf e2 = true).
    { simpl in Hwf. apply andb_true_iff in Hwf. destruct Hwf as [H12 _].
      apply andb_true_iff in H12. exact H12. }
    destruct H12 as [Hwf1 Hwf2].
    assert (Hvar1 : forall x w, In (x, w) (bv_vars e1) -> no_hash x /\ List.length (bvlookup x bv) = w).
    { intros x0 w0 Hin. apply Hvar. simpl. apply in_or_app. left. exact Hin. }
    assert (Hvar2 : forall x w, In (x, w) (bv_vars e2) -> no_hash x /\ List.length (bvlookup x bv) = w).
    { intros x0 w0 Hin. apply Hvar. simpl. apply in_or_app. right. exact Hin. }
    cbn [blast_bits bveval].
    rewrite map_eval_map2_fand.
    rewrite (IH1 bv Hwf1 Hnd Hnh Hvar1), (IH2 bv Hwf2 Hnd Hnh Hvar2).
    reflexivity.
  - (* Or *)
    assert (H12 : bv_wf e1 = true /\ bv_wf e2 = true).
    { simpl in Hwf. apply andb_true_iff in Hwf. destruct Hwf as [H12 _].
      apply andb_true_iff in H12. exact H12. }
    destruct H12 as [Hwf1 Hwf2].
    assert (Hvar1 : forall x w, In (x, w) (bv_vars e1) -> no_hash x /\ List.length (bvlookup x bv) = w).
    { intros x0 w0 Hin. apply Hvar. simpl. apply in_or_app. left. exact Hin. }
    assert (Hvar2 : forall x w, In (x, w) (bv_vars e2) -> no_hash x /\ List.length (bvlookup x bv) = w).
    { intros x0 w0 Hin. apply Hvar. simpl. apply in_or_app. right. exact Hin. }
    cbn [blast_bits bveval].
    rewrite map_eval_map2_for.
    rewrite (IH1 bv Hwf1 Hnd Hnh Hvar1), (IH2 bv Hwf2 Hnd Hnh Hvar2).
    reflexivity.
  - (* Xor *)
    assert (H12 : bv_wf e1 = true /\ bv_wf e2 = true).
    { simpl in Hwf. apply andb_true_iff in Hwf. destruct Hwf as [H12 _].
      apply andb_true_iff in H12. exact H12. }
    destruct H12 as [Hwf1 Hwf2].
    assert (Hvar1 : forall x w, In (x, w) (bv_vars e1) -> no_hash x /\ List.length (bvlookup x bv) = w).
    { intros x0 w0 Hin. apply Hvar. simpl. apply in_or_app. left. exact Hin. }
    assert (Hvar2 : forall x w, In (x, w) (bv_vars e2) -> no_hash x /\ List.length (bvlookup x bv) = w).
    { intros x0 w0 Hin. apply Hvar. simpl. apply in_or_app. right. exact Hin. }
    cbn [blast_bits bveval].
    rewrite map_eval_map2_fxor.
    rewrite (IH1 bv Hwf1 Hnd Hnh Hvar1), (IH2 bv Hwf2 Hnd Hnh Hvar2).
    reflexivity.
  - (* Not *)
    assert (Hwf' : bv_wf e = true) by exact Hwf.
    assert (Hvar' : forall x w, In (x, w) (bv_vars e) -> no_hash x /\ List.length (bvlookup x bv) = w) by exact Hvar.
    cbn [blast_bits bveval].
    rewrite map_eval_map_fnot.
    rewrite (IH bv Hwf' Hnd Hnh Hvar'). reflexivity.
  - (* Shl *)
    assert (Hwf' : bv_wf e = true) by exact Hwf.
    assert (Hvar' : forall x w, In (x, w) (bv_vars e) -> no_hash x /\ List.length (bvlookup x bv) = w) by exact Hvar.
    cbn [blast_bits bveval].
    rewrite map_eval_firstn, map_eval_app, map_eval_skipn, map_eval_repeat_false.
    rewrite (IH bv Hwf' Hnd Hnh Hvar').
    unfold shl_bits. rewrite (bveval_length bv e Hwf'). reflexivity.
  - (* Shr *)
    assert (Hwf' : bv_wf e = true) by exact Hwf.
    assert (Hvar' : forall x w, In (x, w) (bv_vars e) -> no_hash x /\ List.length (bvlookup x bv) = w) by exact Hvar.
    cbn [blast_bits bveval].
    rewrite map_eval_firstn, map_eval_app, map_eval_repeat_false.
    rewrite (IH bv Hwf' Hnd Hnh Hvar').
    unfold shr_bits. rewrite (bveval_length bv e Hwf'). reflexivity.
Qed.

(* ================= ADR-025: comparison circuits ================= *)

(* Unsigned value is below 2^width. *)
Lemma bits_to_nat_bound : forall bs,
  bits_to_nat bs < 2 ^ List.length bs.
Proof.
  induction bs as [|b bs' IH]; simpl.
  - lia.
  - destruct b; simpl; rewrite ?Nat.pow_succ_r'; lia.
Qed.

(* Boolean list equality. *)
Fixpoint beq_list (a b : list bool) : bool :=
  match a, b with
  | [], [] => true
  | x :: a', y :: b' => negb (xorb x y) && beq_list a' b'
  | _, _ => false
  end.

Lemma beq_list_true_iff : forall a b,
  beq_list a b = true <-> a = b.
Proof.
  induction a as [|x a' IHa]; intros b; destruct b as [|y b']; simpl; split; intros H.
  - reflexivity.
  - reflexivity.
  - discriminate.
  - discriminate.
  - discriminate.
  - discriminate.
  - apply andb_true_iff in H. destruct H as [Hxy Hrest].
    apply negb_true_iff in Hxy.
    assert (Heq : x = y) by (destruct x, y; simpl in Hxy; congruence).
    subst y. f_equal. apply (proj1 (IHa b')). exact Hrest.
  - injection H as Hxy Hrest. subst y.
    apply andb_true_iff. split.
    + apply negb_true_iff. destruct x; reflexivity.
    + apply (proj2 (IHa b')). exact Hrest.
Qed.

(* Bitwise equality as a formula: AND of per-bit XNORs. *)
Fixpoint eq_f (a b : list ExactPropSat.formula) : ExactPropSat.formula :=
  match a, b with
  | x :: a', y :: b' => fand (fnot (fxor x y)) (eq_f a' b')
  | [], [] => true_f
  | _, _ => false_f
  end.

Lemma eval_eq_f : forall env a b,
  ExactPropSat.eval env (eq_f a b) = beq_list (map (ExactPropSat.eval env) a) (map (ExactPropSat.eval env) b).
Proof.
  intros env a b. revert b. induction a as [|x a' IHa]; intros b; destruct b as [|y b'].
  - cbn [eq_f beq_list map]. apply eval_true_f.
  - cbn [eq_f beq_list map]. apply eval_false_f.
  - cbn [eq_f beq_list map]. apply eval_false_f.
  - cbn [eq_f beq_list map].
    rewrite eval_fand, eval_fnot, eval_fxor.
    rewrite IHa. reflexivity.
Qed.

(* Unsigned less-than on bool lists, MSB-first. *)
Fixpoint ult_bool (a b : list bool) : bool :=
  match a, b with
  | x :: a', y :: b' => (negb x && y) || (negb (xorb x y) && ult_bool a' b')
  | _, _ => false
  end.

Lemma ult_bool_correct : forall a b,
  List.length a = List.length b ->
  ult_bool a b = true <-> bits_to_nat a < bits_to_nat b.
Proof.
  induction a as [|x a' IHa]; intros b Hlen; destruct b as [|y b'].
  - simpl. split.
    + intros H. discriminate.
    + intros H. lia.
  - simpl in Hlen. discriminate.
  - simpl in Hlen. discriminate.
  - assert (Hlen' : List.length a' = List.length b') by (simpl in Hlen; injection Hlen as H; exact H).
    destruct x, y; simpl.
    + rewrite Hlen'. split.
      * intros H. apply (proj1 (IHa b' Hlen')) in H. lia.
      * intros H. apply (proj2 (IHa b' Hlen')). lia.
    + split.
      * intros H. discriminate.
      * intros H. exfalso. pose proof (bits_to_nat_bound b'). rewrite Hlen' in *. lia.
    + split.
      * intros _. pose proof (bits_to_nat_bound a'). rewrite Hlen' in *. lia.
      * intros _. reflexivity.
    + split.
      * intros H. apply (proj1 (IHa b' Hlen')) in H. exact H.
      * intros H. apply (proj2 (IHa b' Hlen')). exact H.
Qed.

(* Unsigned less-than as a formula: lexicographic, MSB-first. *)
Fixpoint ult_f (a b : list ExactPropSat.formula) : ExactPropSat.formula :=
  match a, b with
  | x :: a', y :: b' => for_ (fand (fnot x) y) (fand (fnot (fxor x y)) (ult_f a' b'))
  | _, _ => false_f
  end.

Lemma eval_ult_f : forall env a b,
  ExactPropSat.eval env (ult_f a b) = ult_bool (map (ExactPropSat.eval env) a) (map (ExactPropSat.eval env) b).
Proof.
  intros env a b. revert b. induction a as [|x a' IHa]; intros b; destruct b as [|y b'].
  - cbn [ult_f ult_bool map]. apply eval_false_f.
  - cbn [ult_f ult_bool map]. apply eval_false_f.
  - cbn [ult_f ult_bool map]. apply eval_false_f.
  - cbn [ult_f ult_bool map].
    rewrite eval_for_, !eval_fand, !eval_fnot, eval_fxor.
    rewrite IHa. reflexivity.
Qed.

(* Two's-complement signed value, in Z. Empty list is 0. *)
Definition signed_value (bs : list bool) : Z :=
  match bs with
  | [] => 0%Z
  | b :: _ => (Z.of_nat (bits_to_nat bs) - (if b then Z.of_nat (2 ^ List.length bs) else 0))%Z
  end.

(* Signed less-than on bool lists: sign-bit case split, same sign falls
   back to unsigned comparison of the full patterns. *)
Definition slt_bool (a b : list bool) : bool :=
  match a, b with
  | x :: a', y :: b' => (x && negb y) || (negb (xorb x y) && ult_bool (x :: a') (y :: b'))
  | _, _ => false
  end.

Lemma slt_bool_correct : forall a b,
  List.length a = List.length b ->
  slt_bool a b = true <-> (signed_value a < signed_value b)%Z.
Proof.
  intros a b Hlen. destruct a as [|x a']; destruct b as [|y b'].
  - simpl. split.
    + intros H. discriminate.
    + intros H. exfalso. lia.
  - simpl in Hlen. discriminate.
  - simpl in Hlen. discriminate.
  - assert (Hlen' : List.length a' = List.length b') by (simpl in Hlen; injection Hlen as H; exact H).
    destruct x, y; simpl.
    + split.
      * intros H. apply (proj1 (ult_bool_correct a' b' Hlen')) in H. rewrite Hlen'. lia.
      * intros H. rewrite Hlen' in H. apply (proj2 (ult_bool_correct a' b' Hlen')). lia.
    + split.
      * intros _. pose proof (bits_to_nat_bound a') as Hb. lia.
      * intros _. reflexivity.
    + split.
      * intros H. discriminate.
      * intros H. exfalso. pose proof (bits_to_nat_bound b') as Hb. lia.
    + split.
      * intros H. apply (proj1 (ult_bool_correct a' b' Hlen')) in H. lia.
      * intros H. apply (proj2 (ult_bool_correct a' b' Hlen')). lia.
Qed.

(* Signed less-than as a formula. *)
Definition slt_f (a b : list ExactPropSat.formula) : ExactPropSat.formula :=
  match a, b with
  | x :: a', y :: b' => for_ (fand x (fnot y)) (fand (fnot (fxor x y)) (ult_f (x :: a') (y :: b')))
  | _, _ => false_f
  end.

Lemma eval_slt_f : forall env a b,
  ExactPropSat.eval env (slt_f a b) = slt_bool (map (ExactPropSat.eval env) a) (map (ExactPropSat.eval env) b).
Proof.
  intros env a b. revert b. induction a as [|x a' IHa]; intros b; destruct b as [|y b'].
  - cbn [slt_f slt_bool map]. apply eval_false_f.
  - cbn [slt_f slt_bool map]. apply eval_false_f.
  - cbn [slt_f slt_bool map]. apply eval_false_f.
  - cbn [slt_f slt_bool map].
    rewrite eval_for_, !eval_fand, !eval_fnot, eval_fxor.
    rewrite eval_ult_f. reflexivity.
Qed.

(* ================= ADR-025: constraints ================= *)

Inductive bvconstraint : Type :=
| BVEq : bvexpr -> bvexpr -> bvconstraint
| BVUlt : bvexpr -> bvexpr -> bvconstraint
| BVSlt : bvexpr -> bvexpr -> bvconstraint.

Definition bvc_vars (c : bvconstraint) : list (string * nat) :=
  match c with
  | BVEq e1 e2 => bv_vars e1 ++ bv_vars e2
  | BVUlt e1 e2 => bv_vars e1 ++ bv_vars e2
  | BVSlt e1 e2 => bv_vars e1 ++ bv_vars e2
  end.

Definition bvc_wf (c : bvconstraint) : bool :=
  match c with
  | BVEq e1 e2 => bv_wf e1 && bv_wf e2 && Nat.eqb (bvwidth e1) (bvwidth e2)
  | BVUlt e1 e2 => bv_wf e1 && bv_wf e2 && Nat.eqb (bvwidth e1) (bvwidth e2)
  | BVSlt e1 e2 => bv_wf e1 && bv_wf e2 && Nat.eqb (bvwidth e1) (bvwidth e2)
  end.

Definition bvconstraint_sat (v : bvenv) (c : bvconstraint) : Prop :=
  match c with
  | BVEq e1 e2 => bveval v e1 = bveval v e2
  | BVUlt e1 e2 => bits_to_nat (bveval v e1) < bits_to_nat (bveval v e2)
  | BVSlt e1 e2 => (signed_value (bveval v e1) < signed_value (bveval v e2))%Z
  end.

Definition blast_constraint (c : bvconstraint) : ExactPropSat.formula :=
  match c with
  | BVEq e1 e2 => eq_f (blast_bits e1) (blast_bits e2)
  | BVUlt e1 e2 => ult_f (blast_bits e1) (blast_bits e2)
  | BVSlt e1 e2 => slt_f (blast_bits e1) (blast_bits e2)
  end.

(* Evaluating the blasted constraint in the encoded assignment is exactly
   the semantic constraint on the bitvector assignment. *)
Lemma eval_blast_constraint : forall bv c,
  bvc_wf c = true ->
  NoDup (map fst bv) ->
  (forall y, In y (map fst bv) -> no_hash y) ->
  (forall x w, In (x, w) (bvc_vars c) -> no_hash x /\ List.length (bvlookup x bv) = w) ->
  (ExactPropSat.eval (to_env bv) (blast_constraint c) = true <-> bvconstraint_sat bv c).
Proof.
  intros bv c Hwf Hnd Hnh Hvar. destruct c as [e1 e2|e1 e2|e1 e2].
  - assert (Hwf1 : bv_wf e1 = true).
    { simpl in Hwf. apply andb_true_iff in Hwf. destruct Hwf as [H12 _].
      apply andb_true_iff in H12. destruct H12 as [H1 _]. exact H1. }
    assert (Hwf2 : bv_wf e2 = true).
    { simpl in Hwf. apply andb_true_iff in Hwf. destruct Hwf as [H12 _].
      apply andb_true_iff in H12. destruct H12 as [_ H2]. exact H2. }
    assert (Hvar1 : forall x w, In (x, w) (bv_vars e1) -> no_hash x /\ List.length (bvlookup x bv) = w).
    { intros x w Hin. apply Hvar. simpl. apply in_or_app. left. exact Hin. }
    assert (Hvar2 : forall x w, In (x, w) (bv_vars e2) -> no_hash x /\ List.length (bvlookup x bv) = w).
    { intros x w Hin. apply Hvar. simpl. apply in_or_app. right. exact Hin. }
    cbn [blast_constraint bvconstraint_sat].
    rewrite eval_eq_f.
    rewrite (blast_correct e1 bv Hwf1 Hnd Hnh Hvar1).
    rewrite (blast_correct e2 bv Hwf2 Hnd Hnh Hvar2).
    apply beq_list_true_iff.
  - assert (Hwf1 : bv_wf e1 = true).
    { simpl in Hwf. apply andb_true_iff in Hwf. destruct Hwf as [H12 _].
      apply andb_true_iff in H12. destruct H12 as [H1 _]. exact H1. }
    assert (Hwf2 : bv_wf e2 = true).
    { simpl in Hwf. apply andb_true_iff in Hwf. destruct Hwf as [H12 _].
      apply andb_true_iff in H12. destruct H12 as [_ H2]. exact H2. }
    assert (Hwidth : bvwidth e1 = bvwidth e2).
    { simpl in Hwf. apply andb_true_iff in Hwf. destruct Hwf as [_ Hw].
      apply Nat.eqb_eq in Hw. exact Hw. }
    assert (Hvar1 : forall x w, In (x, w) (bv_vars e1) -> no_hash x /\ List.length (bvlookup x bv) = w).
    { intros x w Hin. apply Hvar. simpl. apply in_or_app. left. exact Hin. }
    assert (Hvar2 : forall x w, In (x, w) (bv_vars e2) -> no_hash x /\ List.length (bvlookup x bv) = w).
    { intros x w Hin. apply Hvar. simpl. apply in_or_app. right. exact Hin. }
    cbn [blast_constraint bvconstraint_sat].
    rewrite eval_ult_f.
    rewrite (blast_correct e1 bv Hwf1 Hnd Hnh Hvar1).
    rewrite (blast_correct e2 bv Hwf2 Hnd Hnh Hvar2).
    apply ult_bool_correct.
    rewrite (bveval_length bv e1 Hwf1), (bveval_length bv e2 Hwf2). exact Hwidth.
  - assert (Hwf1 : bv_wf e1 = true).
    { simpl in Hwf. apply andb_true_iff in Hwf. destruct Hwf as [H12 _].
      apply andb_true_iff in H12. destruct H12 as [H1 _]. exact H1. }
    assert (Hwf2 : bv_wf e2 = true).
    { simpl in Hwf. apply andb_true_iff in Hwf. destruct Hwf as [H12 _].
      apply andb_true_iff in H12. destruct H12 as [_ H2]. exact H2. }
    assert (Hwidth : bvwidth e1 = bvwidth e2).
    { simpl in Hwf. apply andb_true_iff in Hwf. destruct Hwf as [_ Hw].
      apply Nat.eqb_eq in Hw. exact Hw. }
    assert (Hvar1 : forall x w, In (x, w) (bv_vars e1) -> no_hash x /\ List.length (bvlookup x bv) = w).
    { intros x w Hin. apply Hvar. simpl. apply in_or_app. left. exact Hin. }
    assert (Hvar2 : forall x w, In (x, w) (bv_vars e2) -> no_hash x /\ List.length (bvlookup x bv) = w).
    { intros x w Hin. apply Hvar. simpl. apply in_or_app. right. exact Hin. }
    cbn [blast_constraint bvconstraint_sat].
    rewrite eval_slt_f.
    rewrite (blast_correct e1 bv Hwf1 Hnd Hnh Hvar1).
    rewrite (blast_correct e2 bv Hwf2 Hnd Hnh Hvar2).
    apply slt_bool_correct.
    rewrite (bveval_length bv e1 Hwf1), (bveval_length bv e2 Hwf2). exact Hwidth.
Qed.

(* Unsigned comparison correctness, as a standalone theorem. *)
Theorem unsigned_comparison_correctness : forall bv e1 e2,
  bv_wf e1 = true -> bv_wf e2 = true -> bvwidth e1 = bvwidth e2 ->
  NoDup (map fst bv) ->
  (forall y, In y (map fst bv) -> no_hash y) ->
  (forall x w, In (x, w) (bv_vars e1 ++ bv_vars e2) -> no_hash x /\ List.length (bvlookup x bv) = w) ->
  (ExactPropSat.eval (to_env bv) (ult_f (blast_bits e1) (blast_bits e2)) = true <->
   bits_to_nat (bveval bv e1) < bits_to_nat (bveval bv e2)).
Proof.
  intros bv e1 e2 Hwf1 Hwf2 Hwidth Hnd Hnh Hvar.
  assert (Hwf : bvc_wf (BVUlt e1 e2) = true).
  { cbn [bvc_wf]. apply andb_true_iff. split.
    - apply andb_true_iff. split; assumption.
    - apply Nat.eqb_eq. exact Hwidth. }
  exact (eval_blast_constraint bv (BVUlt e1 e2) Hwf Hnd Hnh Hvar).
Qed.

(* Signed comparison correctness, as a standalone theorem. *)
Theorem signed_comparison_correctness : forall bv e1 e2,
  bv_wf e1 = true -> bv_wf e2 = true -> bvwidth e1 = bvwidth e2 ->
  NoDup (map fst bv) ->
  (forall y, In y (map fst bv) -> no_hash y) ->
  (forall x w, In (x, w) (bv_vars e1 ++ bv_vars e2) -> no_hash x /\ List.length (bvlookup x bv) = w) ->
  (ExactPropSat.eval (to_env bv) (slt_f (blast_bits e1) (blast_bits e2)) = true <->
   (signed_value (bveval bv e1) < signed_value (bveval bv e2))%Z).
Proof.
  intros bv e1 e2 Hwf1 Hwf2 Hwidth Hnd Hnh Hvar.
  assert (Hwf : bvc_wf (BVSlt e1 e2) = true).
  { cbn [bvc_wf]. apply andb_true_iff. split.
    - apply andb_true_iff. split; assumption.
    - apply Nat.eqb_eq. exact Hwidth. }
  exact (eval_blast_constraint bv (BVSlt e1 e2) Hwf Hnd Hnh Hvar).
Qed.

(* Bit-blast completeness: a semantically satisfied constraint blasts to a
   satisfiable formula. *)
Theorem bitblast_completeness : forall bv c,
  bvc_wf c = true ->
  NoDup (map fst bv) ->
  (forall y, In y (map fst bv) -> no_hash y) ->
  (forall x w, In (x, w) (bvc_vars c) -> no_hash x /\ List.length (bvlookup x bv) = w) ->
  bvconstraint_sat bv c ->
  ExactPropSat.sat (blast_constraint c) = true.
Proof.
  intros bv c Hwf Hnd Hnh Hvar Hsat.
  apply (proj2 (sat_iff (blast_constraint c))).
  exists (to_env bv).
  apply (proj2 (eval_blast_constraint bv c Hwf Hnd Hnh Hvar)).
  exact Hsat.
Qed.

(* ================= ADR-025: decoding ================= *)

(* Decidable equality on (string * nat), for deduplicating variable lists. *)
Definition pair_string_nat_dec : forall x y : string * nat, {x = y} + {x <> y}.
Proof.
  intros [x1 w1] [x2 w2].
  destruct (string_dec x1 x2) as [->|Hne1]; destruct (Nat.eq_dec w1 w2) as [->|Hne2].
  - left. reflexivity.
  - right. intros H. apply Hne2. injection H as H. exact H.
  - right. intros H. apply Hne1. injection H as H. exact H.
  - right. intros H. apply Hne1. injection H as H. exact H.
Qed.

(* Decode one variable's bits from a propositional assignment. *)
Definition decode_var (env : ExactPropSat.env) (x : string) (w : nat) : list bool :=
  map (fun i => ExactPropSat.lookup (bit_atom x i) env) (seq 0 w).

(* Decode a whole variable list into a bitvector environment. *)
Definition decode_env (env : ExactPropSat.env) (vars : list (string * nat)) : bvenv :=
  map (fun p => (fst p, decode_var env (fst p) (snd p))) vars.

Lemma decode_var_length : forall env x w,
  List.length (decode_var env x w) = w.
Proof. intros env x w. unfold decode_var. rewrite map_length, seq_length. reflexivity. Qed.

Lemma map_fst_decode_env : forall env vars,
  map fst (decode_env env vars) = map fst vars.
Proof. intros env vars. unfold decode_env. rewrite map_map. reflexivity. Qed.

(* Fitting a list to its own length is the identity. *)
Lemma fit_width_id : forall n bs,
  List.length bs = n -> fit_width n bs = bs.
Proof.
  intros n bs Hlen. unfold fit_width.
  destruct (List.length bs <=? n) eqn:E.
  - apply Nat.leb_le in E.
    replace (n - List.length bs) with 0 by lia.
    simpl. reflexivity.
  - rewrite Hlen. replace (n - n) with 0 by lia. reflexivity.
Qed.

(* Looking a variable up in the decoded environment reads its decoded bits,
   provided every use of that name in the list agrees on the width.
   This width agreement is necessary: mixed-width uses of one name read
   different atom ranges and cannot be decoded consistently. *)
Lemma bvlookup_decode_env : forall env vars x w,
  In (x, w) vars ->
  (forall w1 w2, In (x, w1) vars -> In (x, w2) vars -> w1 = w2) ->
  bvlookup x (decode_env env vars) = decode_var env x w.
Proof.
  intros env vars. induction vars as [|(y, v) rest IH]; intros x w Hin Hagree.
  - simpl in Hin. contradiction.
  - simpl in Hin. destruct Hin as [Heq|Hin].
    + injection Heq as Hy Hv. subst y. subst v.
      unfold decode_env. simpl. rewrite String.eqb_refl. reflexivity.
    + unfold decode_env. simpl.
      destruct (String.eqb x y) eqn:Exy.
      * apply String.eqb_eq in Exy. subst y.
        assert (Hvw : v = w).
        { apply (Hagree v w).
          - left. reflexivity.
          - right. exact Hin. }
        subst v. reflexivity.
      * apply IH.
        -- exact Hin.
        -- intros w1 w2 H1 H2. apply Hagree; right; assumption.
Qed.

(* Assignment decoding correspondence: evaluating the blasted bits of an
   expression in a propositional assignment gives exactly the bitvector
   value of that expression in the decoded environment. *)
Lemma map_eval_blast_decode : forall e env vars,
  bv_wf e = true ->
  (forall x w, In (x, w) (bv_vars e) -> In (x, w) vars) ->
  (forall x w1 w2, In (x, w1) vars -> In (x, w2) vars -> w1 = w2) ->
  map (ExactPropSat.eval env) (blast_bits e) = bveval (decode_env env vars) e.
Proof.
  intros e. induction e as [x w|bs|e1 IH1 e2 IH2|e1 IH1 e2 IH2|e1 IH1 e2 IH2|e1 IH1 e2 IH2|e1 IH1 e2 IH2|e1 IH1 e2 IH2|e IH|e IH n|e IH n]; intros env vars Hwf Hsub Hagree.
  - (* Var *)
    assert (Hsubx : In (x, w) vars) by (apply Hsub; simpl; left; reflexivity).
    cbn [blast_bits bv_vars bveval].
    assert (Hlhs : map (ExactPropSat.eval env) (map (fun i => ExactPropSat.Atom (bit_atom x i)) (seq 0 w)) = decode_var env x w).
    { unfold decode_var. rewrite map_map. reflexivity. }
    rewrite Hlhs.
    rewrite (bvlookup_decode_env env vars x w Hsubx (Hagree x)).
    symmetry. apply fit_width_id. apply decode_var_length.
  - (* Const *)
    cbn [blast_bits bv_vars bveval]. apply map_eval_const.
  - (* Add *)
    assert (H12 : bv_wf e1 = true /\ bv_wf e2 = true).
    { simpl in Hwf. apply andb_true_iff in Hwf. destruct Hwf as [H12 _].
      apply andb_true_iff in H12. exact H12. }
    destruct H12 as [Hwf1 Hwf2].
    assert (Hsub1 : forall x w, In (x, w) (bv_vars e1) -> In (x, w) vars).
    { intros x0 w0 Hin. apply Hsub. simpl. apply in_or_app. left. exact Hin. }
    assert (Hsub2 : forall x w, In (x, w) (bv_vars e2) -> In (x, w) vars).
    { intros x0 w0 Hin. apply Hsub. simpl. apply in_or_app. right. exact Hin. }
    cbn [blast_bits bveval].
    rewrite map_rev, map_eval_add_f.
    rewrite map_rev, map_rev.
    rewrite eval_false_f.
    rewrite (IH1 env vars Hwf1 Hsub1 Hagree), (IH2 env vars Hwf2 Hsub2 Hagree).
    reflexivity.
  - (* Sub *)
    assert (H12 : bv_wf e1 = true /\ bv_wf e2 = true).
    { simpl in Hwf. apply andb_true_iff in Hwf. destruct Hwf as [H12 _].
      apply andb_true_iff in H12. exact H12. }
    destruct H12 as [Hwf1 Hwf2].
    assert (Hsub1 : forall x w, In (x, w) (bv_vars e1) -> In (x, w) vars).
    { intros x0 w0 Hin. apply Hsub. simpl. apply in_or_app. left. exact Hin. }
    assert (Hsub2 : forall x w, In (x, w) (bv_vars e2) -> In (x, w) vars).
    { intros x0 w0 Hin. apply Hsub. simpl. apply in_or_app. right. exact Hin. }
    cbn [blast_bits bveval].
    rewrite map_rev, map_eval_sub_f.
    rewrite map_rev, map_rev.
    rewrite eval_true_f.
    rewrite (IH1 env vars Hwf1 Hsub1 Hagree), (IH2 env vars Hwf2 Hsub2 Hagree).
    reflexivity.
  - (* Mul *)
    assert (H12 : bv_wf e1 = true /\ bv_wf e2 = true).
    { simpl in Hwf. apply andb_true_iff in Hwf. destruct Hwf as [H12 _].
      apply andb_true_iff in H12. exact H12. }
    destruct H12 as [Hwf1 Hwf2].
    assert (Hsub1 : forall x w, In (x, w) (bv_vars e1) -> In (x, w) vars).
    { intros x0 w0 Hin. apply Hsub. simpl. apply in_or_app. left. exact Hin. }
    assert (Hsub2 : forall x w, In (x, w) (bv_vars e2) -> In (x, w) vars).
    { intros x0 w0 Hin. apply Hsub. simpl. apply in_or_app. right. exact Hin. }
    cbn [blast_bits bveval].
    rewrite map_rev, map_eval_mul_f.
    rewrite map_rev, map_rev.
    rewrite (IH1 env vars Hwf1 Hsub1 Hagree), (IH2 env vars Hwf2 Hsub2 Hagree).
    unfold mul_bits. rewrite (bveval_length (decode_env env vars) e1 Hwf1). reflexivity.
  - (* And *)
    assert (H12 : bv_wf e1 = true /\ bv_wf e2 = true).
    { simpl in Hwf. apply andb_true_iff in Hwf. destruct Hwf as [H12 _].
      apply andb_true_iff in H12. exact H12. }
    destruct H12 as [Hwf1 Hwf2].
    assert (Hsub1 : forall x w, In (x, w) (bv_vars e1) -> In (x, w) vars).
    { intros x0 w0 Hin. apply Hsub. simpl. apply in_or_app. left. exact Hin. }
    assert (Hsub2 : forall x w, In (x, w) (bv_vars e2) -> In (x, w) vars).
    { intros x0 w0 Hin. apply Hsub. simpl. apply in_or_app. right. exact Hin. }
    cbn [blast_bits bveval].
    rewrite map_eval_map2_fand.
    rewrite (IH1 env vars Hwf1 Hsub1 Hagree), (IH2 env vars Hwf2 Hsub2 Hagree).
    reflexivity.
  - (* Or *)
    assert (H12 : bv_wf e1 = true /\ bv_wf e2 = true).
    { simpl in Hwf. apply andb_true_iff in Hwf. destruct Hwf as [H12 _].
      apply andb_true_iff in H12. exact H12. }
    destruct H12 as [Hwf1 Hwf2].
    assert (Hsub1 : forall x w, In (x, w) (bv_vars e1) -> In (x, w) vars).
    { intros x0 w0 Hin. apply Hsub. simpl. apply in_or_app. left. exact Hin. }
    assert (Hsub2 : forall x w, In (x, w) (bv_vars e2) -> In (x, w) vars).
    { intros x0 w0 Hin. apply Hsub. simpl. apply in_or_app. right. exact Hin. }
    cbn [blast_bits bveval].
    rewrite map_eval_map2_for.
    rewrite (IH1 env vars Hwf1 Hsub1 Hagree), (IH2 env vars Hwf2 Hsub2 Hagree).
    reflexivity.
  - (* Xor *)
    assert (H12 : bv_wf e1 = true /\ bv_wf e2 = true).
    { simpl in Hwf. apply andb_true_iff in Hwf. destruct Hwf as [H12 _].
      apply andb_true_iff in H12. exact H12. }
    destruct H12 as [Hwf1 Hwf2].
    assert (Hsub1 : forall x w, In (x, w) (bv_vars e1) -> In (x, w) vars).
    { intros x0 w0 Hin. apply Hsub. simpl. apply in_or_app. left. exact Hin. }
    assert (Hsub2 : forall x w, In (x, w) (bv_vars e2) -> In (x, w) vars).
    { intros x0 w0 Hin. apply Hsub. simpl. apply in_or_app. right. exact Hin. }
    cbn [blast_bits bveval].
    rewrite map_eval_map2_fxor.
    rewrite (IH1 env vars Hwf1 Hsub1 Hagree), (IH2 env vars Hwf2 Hsub2 Hagree).
    reflexivity.
  - (* Not *)
    assert (Hwf' : bv_wf e = true) by exact Hwf.
    assert (Hsub' : forall x w, In (x, w) (bv_vars e) -> In (x, w) vars) by exact Hsub.
    cbn [blast_bits bveval].
    rewrite map_eval_map_fnot.
    rewrite (IH env vars Hwf' Hsub' Hagree). reflexivity.
  - (* Shl *)
    assert (Hwf' : bv_wf e = true) by exact Hwf.
    assert (Hsub' : forall x w, In (x, w) (bv_vars e) -> In (x, w) vars) by exact Hsub.
    cbn [blast_bits bveval].
    rewrite map_eval_firstn, map_eval_app, map_eval_skipn, map_eval_repeat_false.
    rewrite (IH env vars Hwf' Hsub' Hagree).
    unfold shl_bits. rewrite (bveval_length (decode_env env vars) e Hwf'). reflexivity.
  - (* Shr *)
    assert (Hwf' : bv_wf e = true) by exact Hwf.
    assert (Hsub' : forall x w, In (x, w) (bv_vars e) -> In (x, w) vars) by exact Hsub.
    cbn [blast_bits bveval].
    rewrite map_eval_firstn, map_eval_app, map_eval_repeat_false.
    rewrite (IH env vars Hwf' Hsub' Hagree).
    unfold shr_bits. rewrite (bveval_length (decode_env env vars) e Hwf'). reflexivity.
Qed.

(* NoDup is preserved when taking first components, under width agreement:
   two pairs with the same name must be the same pair. *)
Lemma NoDup_map_fst : forall l : list (string * nat),
  NoDup l ->
  (forall x : string, forall w1 w2 : nat, In (x, w1) l -> In (x, w2) l -> w1 = w2) ->
  NoDup (map fst l).
Proof.
  induction l as [|(y, v) rest IH]; intros Hnd Hagree.
  - simpl. constructor.
  - apply NoDup_cons_iff in Hnd. destruct Hnd as [Hnin Hnd'].
    simpl. constructor.
    + intros Hin. apply in_map_iff in Hin. destruct Hin as [[y' v'] [Hfst Hin]].
      simpl in Hfst. subst y'.
      assert (Hvv : v' = v).
      { apply (Hagree y v' v).
        - right. exact Hin.
        - left. reflexivity. }
      subst v'. apply Hnin. exact Hin.
    + apply IH.
      * exact Hnd'.
      * intros x w1 w2 H1 H2. apply (Hagree x w1 w2); right; assumption.
Qed.

(* Bit-blast soundness: a satisfying propositional assignment decodes to a
   bitvector assignment satisfying the constraint. The decoded environment
   is built over the deduplicated variable list, so it has NoDup names. *)
Theorem bitblast_soundness : forall c env,
  bvc_wf c = true ->
  (forall x w1 w2, In (x, w1) (bvc_vars c) -> In (x, w2) (bvc_vars c) -> w1 = w2) ->
  (forall x w, In (x, w) (bvc_vars c) -> no_hash x) ->
  ExactPropSat.eval env (blast_constraint c) = true ->
  exists bv, NoDup (map fst bv) /\
            (forall y, In y (map fst bv) -> no_hash y) /\
            (forall x w, In (x, w) (bvc_vars c) -> no_hash x /\ List.length (bvlookup x bv) = w) /\
            bvconstraint_sat bv c.
Proof.
  intros c env Hwf Hagree Hnh Heval.
  set (vars := nodup pair_string_nat_dec (bvc_vars c)).
  set (bv := decode_env env vars).
  assert (HagreeV : forall x w1 w2, In (x, w1) vars -> In (x, w2) vars -> w1 = w2).
  { intros x w1 w2 H1 H2. apply (Hagree x w1 w2).
    - unfold vars in H1. apply nodup_In in H1. exact H1.
    - unfold vars in H2. apply nodup_In in H2. exact H2. }
  assert (HndV : NoDup (map fst bv)).
  { unfold bv. rewrite map_fst_decode_env. apply NoDup_map_fst.
    - unfold vars. apply NoDup_nodup.
    - exact HagreeV. }
  assert (HlenV : forall x w, In (x, w) (bvc_vars c) -> no_hash x /\ List.length (bvlookup x bv) = w).
  { intros x w Hin. split.
    - apply (Hnh x w). exact Hin.
    - unfold bv. rewrite (bvlookup_decode_env env vars x w).
      + apply decode_var_length.
      + unfold vars. apply nodup_In. exact Hin.
      + exact (HagreeV x). }
  exists bv. refine (conj HndV (conj _ (conj _ _))).
  - intros y Hy. unfold bv in Hy. rewrite map_fst_decode_env in Hy.
    unfold vars in Hy. apply in_map_iff in Hy. destruct Hy as [[y' w'] [Hfst Hin]].
    simpl in Hfst. subst y'.
    apply (Hnh y w'). apply nodup_In in Hin. exact Hin.
  - exact HlenV.
  - destruct c as [e1 e2|e1 e2|e1 e2].
    + assert (Hwf1 : bv_wf e1 = true).
      { simpl in Hwf. apply andb_true_iff in Hwf. destruct Hwf as [H12 _].
        apply andb_true_iff in H12. destruct H12 as [H1 _]. exact H1. }
      assert (Hwf2 : bv_wf e2 = true).
      { simpl in Hwf. apply andb_true_iff in Hwf. destruct Hwf as [H12 _].
        apply andb_true_iff in H12. destruct H12 as [_ H2]. exact H2. }
      assert (Hsub1 : forall x w, In (x, w) (bv_vars e1) -> In (x, w) vars).
      { intros x w Hin. unfold vars. apply nodup_In. simpl. apply in_or_app. left. exact Hin. }
      assert (Hsub2 : forall x w, In (x, w) (bv_vars e2) -> In (x, w) vars).
      { intros x w Hin. unfold vars. apply nodup_In. simpl. apply in_or_app. right. exact Hin. }
      cbn [blast_constraint bvconstraint_sat] in Heval |- *.
      rewrite eval_eq_f in Heval.
      rewrite (map_eval_blast_decode e1 env vars Hwf1 Hsub1 HagreeV) in Heval.
      rewrite (map_eval_blast_decode e2 env vars Hwf2 Hsub2 HagreeV) in Heval.
      apply beq_list_true_iff in Heval. exact Heval.
    + assert (Hwf1 : bv_wf e1 = true).
      { simpl in Hwf. apply andb_true_iff in Hwf. destruct Hwf as [H12 _].
        apply andb_true_iff in H12. destruct H12 as [H1 _]. exact H1. }
      assert (Hwf2 : bv_wf e2 = true).
      { simpl in Hwf. apply andb_true_iff in Hwf. destruct Hwf as [H12 _].
        apply andb_true_iff in H12. destruct H12 as [_ H2]. exact H2. }
      assert (Hwidth : bvwidth e1 = bvwidth e2).
      { simpl in Hwf. apply andb_true_iff in Hwf. destruct Hwf as [_ Hw].
        apply Nat.eqb_eq in Hw. exact Hw. }
      assert (Hsub1 : forall x w, In (x, w) (bv_vars e1) -> In (x, w) vars).
      { intros x w Hin. unfold vars. apply nodup_In. simpl. apply in_or_app. left. exact Hin. }
      assert (Hsub2 : forall x w, In (x, w) (bv_vars e2) -> In (x, w) vars).
      { intros x w Hin. unfold vars. apply nodup_In. simpl. apply in_or_app. right. exact Hin. }
      cbn [blast_constraint bvconstraint_sat] in Heval |- *.
      rewrite eval_ult_f in Heval.
      rewrite (map_eval_blast_decode e1 env vars Hwf1 Hsub1 HagreeV) in Heval.
      rewrite (map_eval_blast_decode e2 env vars Hwf2 Hsub2 HagreeV) in Heval.
      assert (Hlen : List.length (bveval bv e1) = List.length (bveval bv e2)).
      { rewrite (bveval_length bv e1 Hwf1), (bveval_length bv e2 Hwf2). exact Hwidth. }
      apply (proj1 (ult_bool_correct _ _ Hlen)). exact Heval.
    + assert (Hwf1 : bv_wf e1 = true).
      { simpl in Hwf. apply andb_true_iff in Hwf. destruct Hwf as [H12 _].
        apply andb_true_iff in H12. destruct H12 as [H1 _]. exact H1. }
      assert (Hwf2 : bv_wf e2 = true).
      { simpl in Hwf. apply andb_true_iff in Hwf. destruct Hwf as [H12 _].
        apply andb_true_iff in H12. destruct H12 as [_ H2]. exact H2. }
      assert (Hwidth : bvwidth e1 = bvwidth e2).
      { simpl in Hwf. apply andb_true_iff in Hwf. destruct Hwf as [_ Hw].
        apply Nat.eqb_eq in Hw. exact Hw. }
      assert (Hsub1 : forall x w, In (x, w) (bv_vars e1) -> In (x, w) vars).
      { intros x w Hin. unfold vars. apply nodup_In. simpl. apply in_or_app. left. exact Hin. }
      assert (Hsub2 : forall x w, In (x, w) (bv_vars e2) -> In (x, w) vars).
      { intros x w Hin. unfold vars. apply nodup_In. simpl. apply in_or_app. right. exact Hin. }
      cbn [blast_constraint bvconstraint_sat] in Heval |- *.
      rewrite eval_slt_f in Heval.
      rewrite (map_eval_blast_decode e1 env vars Hwf1 Hsub1 HagreeV) in Heval.
      rewrite (map_eval_blast_decode e2 env vars Hwf2 Hsub2 HagreeV) in Heval.
      assert (Hlen : List.length (bveval bv e1) = List.length (bveval bv e2)).
      { rewrite (bveval_length bv e1 Hwf1), (bveval_length bv e2 Hwf2). exact Hwidth. }
      apply (proj1 (slt_bool_correct _ _ Hlen)). exact Heval.
Qed.

(* Exact SMT satisfiability equivalence: the blasted formula is satisfiable
   exactly when the constraint is satisfiable by a well-formed bitvector
   assignment. *)
Theorem smt_satisfiability_equivalence : forall c,
  bvc_wf c = true ->
  (forall x w1 w2, In (x, w1) (bvc_vars c) -> In (x, w2) (bvc_vars c) -> w1 = w2) ->
  (forall x w, In (x, w) (bvc_vars c) -> no_hash x) ->
  (ExactPropSat.sat (blast_constraint c) = true <->
   exists bv, NoDup (map fst bv) /\
             (forall y, In y (map fst bv) -> no_hash y) /\
             (forall x w, In (x, w) (bvc_vars c) -> no_hash x /\ List.length (bvlookup x bv) = w) /\
             bvconstraint_sat bv c).
Proof.
  intros c Hwf Hagree Hnh. split.
  - intros Hsat. apply (proj1 (sat_iff (blast_constraint c))) in Hsat.
    destruct Hsat as [env Heval].
    exact (bitblast_soundness c env Hwf Hagree Hnh Heval).
  - intros [bv [Hnd [HnhB [HlenB Hsat]]]].
    exact (bitblast_completeness bv c Hwf Hnd HnhB HlenB Hsat).
Qed.

(* ================= ADR-031: width consistency validator ================= *)

(* A pair (y, v) agrees with the width w claimed for name x when it is a
   different name, or the same name with the same width. A width conflict
   is a name occurring with two different widths — the mixed-width
   counterexample of ADR-025, for which no consistent decode exists. *)
Definition agree_with (x : string) (w : nat) (p : string * nat) : bool :=
  if String.eqb (fst p) x then Nat.eqb (snd p) w else true.

(* Decidable validator: true exactly when no name occurs with two
   different widths. *)
Fixpoint width_consistent (vars : list (string * nat)) : bool :=
  match vars with
  | [] => true
  | (x, w) :: rest => forallb (agree_with x w) rest && width_consistent rest
  end.

Lemma forallb_agree_with : forall x w rest,
  forallb (agree_with x w) rest = true ->
  forall w', In (x, w') rest -> w' = w.
Proof.
  intros x w rest Hfb w' Hin.
  rewrite forallb_forall in Hfb.
  specialize (Hfb (x, w') Hin). unfold agree_with in Hfb. simpl in Hfb.
  rewrite String.eqb_refl in Hfb.
  apply Nat.eqb_eq in Hfb. exact Hfb.
Qed.

(* Validator soundness: a true verdict means width agreement holds. *)
Lemma width_consistent_sound : forall vars,
  width_consistent vars = true ->
  forall x w1 w2, In (x, w1) vars -> In (x, w2) vars -> w1 = w2.
Proof.
  induction vars as [|(y, v) rest IH]; intros Hc x w1 w2 H1 H2.
  - simpl in H1. contradiction.
  - simpl in Hc. apply andb_true_iff in Hc. destruct Hc as [Hfb Hc'].
    simpl in H1. simpl in H2. destruct H1 as [H1 | H1]; destruct H2 as [H2 | H2].
    + rewrite H1 in H2. injection H2 as Heq. exact Heq.
    + injection H1 as Hyx Hv1. subst y.
      assert (Hw2 : w2 = v) by (apply (forallb_agree_with x v rest Hfb w2 H2)).
      rewrite <- Hv1. symmetry. exact Hw2.
    + injection H2 as Hyx Hv2. subst y.
      assert (Hw1 : w1 = v) by (apply (forallb_agree_with x v rest Hfb w1 H1)).
      rewrite <- Hv2. exact Hw1.
    + apply (IH Hc' x w1 w2 H1 H2).
Qed.

(* Validator completeness: width agreement makes the verdict true. *)
Lemma width_consistent_complete : forall vars,
  (forall x w1 w2, In (x, w1) vars -> In (x, w2) vars -> w1 = w2) ->
  width_consistent vars = true.
Proof.
  induction vars as [|(y, v) rest IH]; intros Hagree.
  - reflexivity.
  - simpl. apply andb_true_iff. split.
    + rewrite forallb_forall. intros [z u] Hin. unfold agree_with. simpl.
      destruct (String.eqb z y) eqn:Ez.
      * apply String.eqb_eq in Ez. subst z.
        apply Nat.eqb_eq. symmetry. apply (Hagree y v u).
        -- left. reflexivity.
        -- right. exact Hin.
      * reflexivity.
    + apply IH. intros x w1 w2 H1 H2. apply (Hagree x w1 w2); right; assumption.
Qed.

(* ================= ADR-031: finite search space ================= *)

(* All bitstrings of width w, MSB-first. *)
Fixpoint all_bits (w : nat) : list (list bool) :=
  match w with
  | 0 => [[]]
  | S w' => map (cons true) (all_bits w') ++ map (cons false) (all_bits w')
  end.

Lemma all_bits_length : forall w bs,
  In bs (all_bits w) -> List.length bs = w.
Proof.
  induction w as [|w' IH]; intros bs Hin.
  - simpl in Hin. destruct Hin as [Hin | []].
    subst bs. reflexivity.
  - simpl in Hin. apply in_app_or in Hin. destruct Hin as [Hin | Hin].
    + apply in_map_iff in Hin. destruct Hin as [bs' [Hbs Hin']].
      subst bs. simpl. rewrite (IH bs' Hin'). reflexivity.
    + apply in_map_iff in Hin. destruct Hin as [bs' [Hbs Hin']].
      subst bs. simpl. rewrite (IH bs' Hin'). reflexivity.
Qed.

Lemma all_bits_complete : forall w bs,
  List.length bs = w -> In bs (all_bits w).
Proof.
  induction w as [|w' IH]; intros bs Hlen.
  - destruct bs as [|b bs'].
    + left. reflexivity.
    + simpl in Hlen. discriminate.
  - destruct bs as [|b bs'].
    + simpl in Hlen. discriminate.
    + simpl. apply in_or_app. destruct b.
      * left. apply in_map_iff. exists bs'. split.
        -- reflexivity.
        -- apply IH. simpl in Hlen. injection Hlen as Hlen. exact Hlen.
      * right. apply in_map_iff. exists bs'. split.
        -- reflexivity.
        -- apply IH. simpl in Hlen. injection Hlen as Hlen. exact Hlen.
Qed.

(* All bitvector envs over a var list, in var-list order. *)
Fixpoint all_envs (vars : list (string * nat)) : list bvenv :=
  match vars with
  | [] => [[]]
  | (x, w) :: rest =>
      flat_map (fun bs => map (fun env => (x, bs) :: env) (all_envs rest))
               (all_bits w)
  end.

(* Every enumerated env has exactly the var-list names, in order, with
   the right widths. Needs NoDup names: with a duplicate name at two
   widths the lookup length claim is false — the mixed-width case. *)
Lemma all_envs_shape : forall vars bv,
  NoDup (map fst vars) ->
  In bv (all_envs vars) ->
  map fst bv = map fst vars /\
  (forall x w, In (x, w) vars -> List.length (bvlookup x bv) = w).
Proof.
  induction vars as [|(y, v) rest IH]; intros bv Hnd Hin.
  - simpl in Hin. destruct Hin as [Hin | []].
    subst bv. split.
    + reflexivity.
    + intros x w Hx. simpl in Hx. contradiction.
  - simpl in Hin. apply NoDup_cons_iff in Hnd. destruct Hnd as [Hnin Hnd'].
    apply in_flat_map in Hin. destruct Hin as [bs [Hbs Hin]].
    cbn in Hin. apply in_map_iff in Hin. destruct Hin as [env [Henv HenvIn]].
    cbn in Henv. subst bv.
    destruct (IH env Hnd' HenvIn) as [Hfst Hlen]. split.
    + simpl. rewrite Hfst. reflexivity.
    + intros x w Hx. simpl in Hx. destruct Hx as [Hx | Hx].
      * injection Hx as -> ->. simpl. rewrite String.eqb_refl. simpl.
        rewrite (all_bits_length w bs Hbs). reflexivity.
      * assert (Hne : x <> y).
        { intro Heq. apply Hnin. subst x. apply (in_map fst rest (y, w) Hx). }
        simpl. rewrite (proj2 (String.eqb_neq x y) Hne).
        apply Hlen. exact Hx.
Qed.

(* Every well-shaped env is enumerated. *)
Lemma all_envs_complete : forall vars bv,
  NoDup (map fst vars) ->
  map fst bv = map fst vars ->
  (forall x w, In (x, w) vars -> List.length (bvlookup x bv) = w) ->
  In bv (all_envs vars).
Proof.
  induction vars as [|(y, v) rest IH]; intros bv Hnd Hfst Hlen.
  - simpl in Hfst. destruct bv as [|(y', bs) bv'].
    + left. reflexivity.
    + simpl in Hfst. discriminate.
  - simpl in Hfst. destruct bv as [|(y', bs) bv'].
    + simpl in Hfst. discriminate.
    + simpl in Hfst. injection Hfst as Hy' Hfst'.
      apply NoDup_cons_iff in Hnd. destruct Hnd as [Hnin Hnd'].
      assert (Hbs : List.length bs = v).
      { specialize (Hlen y v (or_introl eq_refl)). simpl in Hlen.
        rewrite Hy' in Hlen. rewrite String.eqb_refl in Hlen. cbn in Hlen.
        exact Hlen. }
      assert (Hlen' : forall x w, In (x, w) rest -> List.length (bvlookup x bv') = w).
      { intros x w Hx.
        assert (Hne : x <> y').
        { intro Heq. apply Hnin. subst x. rewrite <- Hy'.
          apply (in_map fst rest (y', w) Hx). }
        specialize (Hlen x w (or_intror Hx)). simpl in Hlen.
        rewrite (proj2 (String.eqb_neq x y') Hne) in Hlen. exact Hlen. }
      simpl. apply in_flat_map. exists bs. split.
      * apply all_bits_complete. exact Hbs.
      * cbn. apply in_map_iff. exists bv'. split.
        -- rewrite Hy'. reflexivity.
        -- exact (IH bv' Hnd' Hfst' Hlen').
Qed.

(* Canonical env over exactly vars, taking each name's bits from bv. *)
Definition normalize (bv : bvenv) (vars : list (string * nat)) : bvenv :=
  map (fun p => (fst p, bvlookup (fst p) bv)) vars.

Lemma normalize_fst : forall bv vars,
  map fst (normalize bv vars) = map fst vars.
Proof.
  intros bv vars. unfold normalize. rewrite map_map. apply map_ext_in.
  intros [x w] Hin. reflexivity.
Qed.

Lemma normalize_lookup : forall bv vars x,
  In x (map fst vars) ->
  bvlookup x (normalize bv vars) = bvlookup x bv.
Proof.
  intros bv vars x Hin. induction vars as [|(y, v) rest IH].
  - simpl in Hin. contradiction.
  - simpl in Hin. destruct Hin as [Hin | Hin].
    + subst y. unfold normalize. simpl. rewrite String.eqb_refl. reflexivity.
    + unfold normalize. simpl. destruct (String.eqb x y) eqn:Exy.
      * apply String.eqb_eq in Exy. subst y. reflexivity.
      * apply IH. exact Hin.
Qed.

Lemma normalize_length : forall bv vars x w,
  In (x, w) vars ->
  List.length (bvlookup x bv) = w ->
  List.length (bvlookup x (normalize bv vars)) = w.
Proof.
  intros bv vars x w Hin Hlen.
  rewrite (normalize_lookup bv vars x).
  - exact Hlen.
  - apply (in_map fst vars (x, w) Hin).
Qed.

(* Evaluation of an expression depends on the env only through lookups
   of its own variables. *)
Lemma bveval_ext : forall e v1 v2,
  (forall x w, In (x, w) (bv_vars e) -> bvlookup x v1 = bvlookup x v2) ->
  bveval v1 e = bveval v2 e.
Proof.
  induction e as [x w|bs|e1 IH1 e2 IH2|e1 IH1 e2 IH2|e1 IH1 e2 IH2|e1 IH1 e2 IH2|e1 IH1 e2 IH2|e1 IH1 e2 IH2|e IH|e IH n|e IH n]; intros v1 v2 Hext.
  - simpl. f_equal. apply (Hext x w). simpl. left. reflexivity.
  - reflexivity.
  - simpl. rewrite (IH1 v1 v2).
    + rewrite (IH2 v1 v2).
      * reflexivity.
      * intros x w Hin. apply (Hext x w). simpl. apply in_or_app. right. exact Hin.
    + intros x w Hin. apply (Hext x w). simpl. apply in_or_app. left. exact Hin.
  - simpl. rewrite (IH1 v1 v2).
    + rewrite (IH2 v1 v2).
      * reflexivity.
      * intros x w Hin. apply (Hext x w). simpl. apply in_or_app. right. exact Hin.
    + intros x w Hin. apply (Hext x w). simpl. apply in_or_app. left. exact Hin.
  - simpl. rewrite (IH1 v1 v2).
    + rewrite (IH2 v1 v2).
      * reflexivity.
      * intros x w Hin. apply (Hext x w). simpl. apply in_or_app. right. exact Hin.
    + intros x w Hin. apply (Hext x w). simpl. apply in_or_app. left. exact Hin.
  - simpl. rewrite (IH1 v1 v2).
    + rewrite (IH2 v1 v2).
      * reflexivity.
      * intros x w Hin. apply (Hext x w). simpl. apply in_or_app. right. exact Hin.
    + intros x w Hin. apply (Hext x w). simpl. apply in_or_app. left. exact Hin.
  - simpl. rewrite (IH1 v1 v2).
    + rewrite (IH2 v1 v2).
      * reflexivity.
      * intros x w Hin. apply (Hext x w). simpl. apply in_or_app. right. exact Hin.
    + intros x w Hin. apply (Hext x w). simpl. apply in_or_app. left. exact Hin.
  - simpl. rewrite (IH1 v1 v2).
    + rewrite (IH2 v1 v2).
      * reflexivity.
      * intros x w Hin. apply (Hext x w). simpl. apply in_or_app. right. exact Hin.
    + intros x w Hin. apply (Hext x w). simpl. apply in_or_app. left. exact Hin.
  - simpl. rewrite (IH v1 v2 Hext). reflexivity.
  - simpl. rewrite (IH v1 v2 Hext). reflexivity.
  - simpl. rewrite (IH v1 v2 Hext). reflexivity.
Qed.

(* Normalizing an env over the constraint's variables preserves
   satisfaction: the constraint only reads its own variables. *)
Lemma normalize_sat : forall bv vars c,
  (forall x w, In (x, w) (bvc_vars c) -> bvlookup x (normalize bv vars) = bvlookup x bv) ->
  bvconstraint_sat bv c -> bvconstraint_sat (normalize bv vars) c.
Proof.
  intros bv vars c Hnorm Hsat. destruct c as [e1 e2|e1 e2|e1 e2]; simpl in *.
  - assert (E1 : bveval (normalize bv vars) e1 = bveval bv e1).
    { symmetry. apply (bveval_ext e1 bv (normalize bv vars)).
      intros x w Hin. symmetry. apply (Hnorm x w). apply in_or_app. left. exact Hin. }
    assert (E2 : bveval (normalize bv vars) e2 = bveval bv e2).
    { symmetry. apply (bveval_ext e2 bv (normalize bv vars)).
      intros x w Hin. symmetry. apply (Hnorm x w). apply in_or_app. right. exact Hin. }
    rewrite E1, E2. exact Hsat.
  - assert (E1 : bveval (normalize bv vars) e1 = bveval bv e1).
    { symmetry. apply (bveval_ext e1 bv (normalize bv vars)).
      intros x w Hin. symmetry. apply (Hnorm x w). apply in_or_app. left. exact Hin. }
    assert (E2 : bveval (normalize bv vars) e2 = bveval bv e2).
    { symmetry. apply (bveval_ext e2 bv (normalize bv vars)).
      intros x w Hin. symmetry. apply (Hnorm x w). apply in_or_app. right. exact Hin. }
    rewrite E1, E2. exact Hsat.
  - assert (E1 : bveval (normalize bv vars) e1 = bveval bv e1).
    { symmetry. apply (bveval_ext e1 bv (normalize bv vars)).
      intros x w Hin. symmetry. apply (Hnorm x w). apply in_or_app. left. exact Hin. }
    assert (E2 : bveval (normalize bv vars) e2 = bveval bv e2).
    { symmetry. apply (bveval_ext e2 bv (normalize bv vars)).
      intros x w Hin. symmetry. apply (Hnorm x w). apply in_or_app. right. exact Hin. }
    rewrite E1, E2. exact Hsat.
Qed.

(* ================= ADR-031: typed solver ================= *)

(* The three solver outcomes. Invalid is a distinct outcome, never a
   synonym for UNSAT: it fires exactly when the input is ill-formed or
   width-inconsistent. *)
Inductive solver_result : Type :=
  | SatResult : bvenv -> solver_result
  | UnsatResult : solver_result
  | InvalidResult : solver_result.

(* Boolean check of a candidate env: evaluate the blasted constraint in
   the encoded assignment. Bool/nat/string only — no Z in this path. *)
Definition check_bv (c : bvconstraint) (bv : bvenv) : bool :=
  ExactPropSat.eval (to_env bv) (blast_constraint c).

(* The solver: reject ill-formed or width-inconsistent inputs as
   Invalid; otherwise search the finite env space over the deduplicated
   variable list and return the first satisfying env, or Unsat. *)
Definition solve_constraint (c : bvconstraint) : solver_result :=
  if bvc_wf c then
    if width_consistent (bvc_vars c) then
      match find (check_bv c) (all_envs (nodup pair_string_nat_dec (bvc_vars c))) with
      | Some bv => SatResult bv
      | None => UnsatResult
      end
    else InvalidResult
  else InvalidResult.

(* The boolean check agrees with the semantic constraint on every
   enumerated env. *)
Lemma check_bv_correct : forall c bv,
  bvc_wf c = true ->
  width_consistent (bvc_vars c) = true ->
  (forall x w, In (x, w) (bvc_vars c) -> no_hash x) ->
  In bv (all_envs (nodup pair_string_nat_dec (bvc_vars c))) ->
  (check_bv c bv = true <-> bvconstraint_sat bv c).
Proof.
  intros c bv Hwf Hwc Hnh Hin.
  set (vars := nodup pair_string_nat_dec (bvc_vars c)).
  assert (Hagree : forall x w1 w2, In (x, w1) (bvc_vars c) -> In (x, w2) (bvc_vars c) -> w1 = w2).
  { apply (width_consistent_sound (bvc_vars c) Hwc). }
  assert (HagreeV : forall x w1 w2, In (x, w1) vars -> In (x, w2) vars -> w1 = w2).
  { intros x w1 w2 H1 H2. apply (Hagree x w1 w2).
    - unfold vars in H1. apply nodup_In in H1. exact H1.
    - unfold vars in H2. apply nodup_In in H2. exact H2. }
  assert (HndV : NoDup (map fst vars)).
  { apply NoDup_map_fst.
    - unfold vars. apply NoDup_nodup.
    - exact HagreeV. }
  destruct (all_envs_shape vars bv HndV Hin) as [Hfst Hlen].
  assert (Hnd : NoDup (map fst bv)).
  { rewrite Hfst. exact HndV. }
  assert (HnhB : forall y, In y (map fst bv) -> no_hash y).
  { intros y Hy. rewrite Hfst in Hy. apply in_map_iff in Hy.
    destruct Hy as [[y' w'] [Hfst' HinV]]. simpl in Hfst'. subst y'.
    unfold vars in HinV. apply nodup_In in HinV. apply (Hnh y w'). exact HinV. }
  assert (Hvar : forall x w, In (x, w) (bvc_vars c) -> no_hash x /\ List.length (bvlookup x bv) = w).
  { intros x w Hxw. split.
    - apply (Hnh x w). exact Hxw.
    - apply Hlen. unfold vars. apply nodup_In. exact Hxw. }
  unfold check_bv. apply (eval_blast_constraint bv c Hwf Hnd HnhB Hvar).
Qed.

(* Outcome conditions: Sat and Unsat only fire on well-formed,
   width-consistent inputs; Invalid only fires otherwise. *)
Lemma solve_sat_wf : forall c bv,
  solve_constraint c = SatResult bv -> bvc_wf c = true /\ width_consistent (bvc_vars c) = true.
Proof.
  intros c bv H. unfold solve_constraint in H.
  destruct (bvc_wf c) eqn:Ewf.
  - destruct (width_consistent (bvc_vars c)) eqn:Ewc.
    + split; reflexivity.
    + discriminate H.
  - discriminate H.
Qed.

Lemma solve_unsat_wf : forall c,
  solve_constraint c = UnsatResult -> bvc_wf c = true /\ width_consistent (bvc_vars c) = true.
Proof.
  intros c H. unfold solve_constraint in H.
  destruct (bvc_wf c) eqn:Ewf.
  - destruct (width_consistent (bvc_vars c)) eqn:Ewc.
    + split; reflexivity.
    + discriminate H.
  - discriminate H.
Qed.

Lemma solve_invalid_cases : forall c,
  solve_constraint c = InvalidResult -> bvc_wf c = false \/ width_consistent (bvc_vars c) = false.
Proof.
  intros c H. unfold solve_constraint in H.
  destruct (bvc_wf c) eqn:Ewf.
  - destruct (width_consistent (bvc_vars c)) eqn:Ewc.
    + destruct (find (check_bv c) (all_envs (nodup pair_string_nat_dec (bvc_vars c)))) eqn:Ef.
      * discriminate H.
      * discriminate H.
    + right. reflexivity.
  - left. reflexivity.
Qed.

(* Any satisfying witness normalizes into the solver's search space. *)
Lemma normalize_witness : forall c bv,
  width_consistent (bvc_vars c) = true ->
  (forall x w, In (x, w) (bvc_vars c) -> no_hash x /\ List.length (bvlookup x bv) = w) ->
  bvconstraint_sat bv c ->
  exists bv',
    In bv' (all_envs (nodup pair_string_nat_dec (bvc_vars c))) /\
    bvconstraint_sat bv' c.
Proof.
  intros c bv Hwc Hvar Hsat.
  set (vars := nodup pair_string_nat_dec (bvc_vars c)).
  assert (Hagree : forall x w1 w2, In (x, w1) (bvc_vars c) -> In (x, w2) (bvc_vars c) -> w1 = w2).
  { apply (width_consistent_sound (bvc_vars c) Hwc). }
  assert (HagreeV : forall x w1 w2, In (x, w1) vars -> In (x, w2) vars -> w1 = w2).
  { intros x w1 w2 H1 H2. apply (Hagree x w1 w2).
    - unfold vars in H1. apply nodup_In in H1. exact H1.
    - unfold vars in H2. apply nodup_In in H2. exact H2. }
  assert (HndV : NoDup (map fst vars)).
  { apply NoDup_map_fst.
    - unfold vars. apply NoDup_nodup.
    - exact HagreeV. }
  set (bv' := normalize bv vars).
  assert (Hnorm : forall x w, In (x, w) (bvc_vars c) -> bvlookup x bv' = bvlookup x bv).
  { intros x w Hxw. unfold bv'. apply normalize_lookup.
    apply (in_map fst vars (x, w)).
    unfold vars. apply nodup_In. exact Hxw. }
  assert (Hsat' : bvconstraint_sat bv' c).
  { apply (normalize_sat bv vars c).
    - intros x w Hxw. apply (Hnorm x w). exact Hxw.
    - exact Hsat. }
  assert (Hin' : In bv' (all_envs vars)).
  { apply (all_envs_complete vars bv' HndV).
    - unfold bv'. apply normalize_fst.
    - intros x w Hxw. apply (normalize_length bv vars x w).
      + exact Hxw.
      + assert (HxwC : In (x, w) (bvc_vars c)).
        { unfold vars in Hxw. apply nodup_In in Hxw. exact Hxw. }
        apply (proj2 (Hvar x w HxwC)). }
  exists bv'. split.
  - exact Hin'.
  - exact Hsat'.
Qed.

(* SAT soundness: a returned assignment satisfies the original constraint. *)
Theorem solve_sound_sat : forall c bv,
  bvc_wf c = true ->
  width_consistent (bvc_vars c) = true ->
  (forall x w, In (x, w) (bvc_vars c) -> no_hash x) ->
  solve_constraint c = SatResult bv ->
  bvconstraint_sat bv c.
Proof.
  intros c bv Hwf Hwc Hnh Hsolve.
  unfold solve_constraint in Hsolve.
  rewrite Hwf in Hsolve. rewrite Hwc in Hsolve.
  destruct (find (check_bv c) (all_envs (nodup pair_string_nat_dec (bvc_vars c)))) as [bv' |] eqn:Ef.
  - injection Hsolve as Heq. subst bv'.
    apply find_some in Ef. destruct Ef as [Hin Hchk].
    apply (proj1 (check_bv_correct c bv Hwf Hwc Hnh Hin)). exact Hchk.
  - discriminate Hsolve.
Qed.

(* UNSAT soundness: no well-formed assignment satisfies the constraint. *)
Theorem solve_sound_unsat : forall c,
  bvc_wf c = true ->
  width_consistent (bvc_vars c) = true ->
  (forall x w, In (x, w) (bvc_vars c) -> no_hash x) ->
  solve_constraint c = UnsatResult ->
  forall bv,
  NoDup (map fst bv) ->
  (forall y, In y (map fst bv) -> no_hash y) ->
  (forall x w, In (x, w) (bvc_vars c) -> no_hash x /\ List.length (bvlookup x bv) = w) ->
  ~ bvconstraint_sat bv c.
Proof.
  intros c Hwf Hwc Hnh Hsolve bv Hnd HnhB Hvar Hsat.
  destruct (normalize_witness c bv Hwc Hvar Hsat) as [bv' [Hin' Hsat']].
  assert (Hchk : check_bv c bv' = true).
  { apply (proj2 (check_bv_correct c bv' Hwf Hwc Hnh Hin')). exact Hsat'. }
  unfold solve_constraint in Hsolve.
  rewrite Hwf in Hsolve. rewrite Hwc in Hsolve.
  destruct (find (check_bv c) (all_envs (nodup pair_string_nat_dec (bvc_vars c)))) as [bv'' |] eqn:Ef.
  - discriminate Hsolve.
  - pose proof (find_none (check_bv c) (all_envs (nodup pair_string_nat_dec (bvc_vars c))) Ef) as Hnone.
    specialize (Hnone bv' Hin'). rewrite Hchk in Hnone. discriminate Hnone.
Qed.

(* Solver completeness: a satisfying witness means the solver finds one. *)
Theorem solve_complete : forall c bv,
  bvc_wf c = true ->
  width_consistent (bvc_vars c) = true ->
  (forall x w, In (x, w) (bvc_vars c) -> no_hash x) ->
  NoDup (map fst bv) ->
  (forall y, In y (map fst bv) -> no_hash y) ->
  (forall x w, In (x, w) (bvc_vars c) -> no_hash x /\ List.length (bvlookup x bv) = w) ->
  bvconstraint_sat bv c ->
  exists bv', solve_constraint c = SatResult bv'.
Proof.
  intros c bv Hwf Hwc Hnh Hnd HnhB Hvar Hsat.
  destruct (normalize_witness c bv Hwc Hvar Hsat) as [bv' [Hin' Hsat']].
  assert (Hchk : check_bv c bv' = true).
  { apply (proj2 (check_bv_correct c bv' Hwf Hwc Hnh Hin')). exact Hsat'. }
  unfold solve_constraint. rewrite Hwf. rewrite Hwc.
  destruct (find (check_bv c) (all_envs (nodup pair_string_nat_dec (bvc_vars c)))) as [bv'' |] eqn:Ef.
  - exists bv''. reflexivity.
  - pose proof (find_none (check_bv c) (all_envs (nodup pair_string_nat_dec (bvc_vars c))) Ef) as Hnone.
    specialize (Hnone bv' Hin'). rewrite Hchk in Hnone. discriminate Hnone.
Qed.

(* Extraction correspondence: a returned assignment evaluates the blasted
   constraint to true — the claim the native driver checks. *)
Theorem solve_sat_eval : forall c bv,
  solve_constraint c = SatResult bv ->
  ExactPropSat.eval (to_env bv) (blast_constraint c) = true.
Proof.
  intros c bv Hsolve.
  unfold solve_constraint in Hsolve.
  destruct (bvc_wf c) eqn:Ewf.
  - destruct (width_consistent (bvc_vars c)) eqn:Ewc.
    + destruct (find (check_bv c) (all_envs (nodup pair_string_nat_dec (bvc_vars c)))) as [bv' |] eqn:Ef.
      * injection Hsolve as Heq. subst bv'.
        apply find_some in Ef. destruct Ef as [Hin Hchk].
        unfold check_bv in Hchk. exact Hchk.
      * discriminate Hsolve.
    + discriminate Hsolve.
  - discriminate Hsolve.
Qed.

(* ================= ADR-031: Invalid fires exactly on ill-formed input ================= *)

(* In a well-formed expression every occurrence of a name carries the
   expression's own width. *)
Lemma bv_wf_width_uniform : forall e,
  bv_wf e = true ->
  forall x w, In (x, w) (bv_vars e) -> w = bvwidth e.
Proof.
  induction e as [x w|bs|e1 IH1 e2 IH2|e1 IH1 e2 IH2|e1 IH1 e2 IH2|e1 IH1 e2 IH2|e1 IH1 e2 IH2|e1 IH1 e2 IH2|e IH|e IH n|e IH n]; intros Hwf y w0 Hin.
  - simpl in Hin. destruct Hin as [Hin | []].
    injection Hin as Heq1 Heq2. simpl. symmetry. exact Heq2.
  - simpl in Hin. contradiction.
  - simpl in Hwf. apply andb_true_iff in Hwf. destruct Hwf as [H12 Heq].
    apply andb_true_iff in H12. destruct H12 as [Hwf1 Hwf2].
    apply Nat.eqb_eq in Heq.
    simpl in Hin. apply in_app_or in Hin. destruct Hin as [Hin | Hin].
    + simpl. apply (IH1 Hwf1 y w0 Hin).
    + simpl. rewrite Heq. apply (IH2 Hwf2 y w0 Hin).
  - simpl in Hwf. apply andb_true_iff in Hwf. destruct Hwf as [H12 Heq].
    apply andb_true_iff in H12. destruct H12 as [Hwf1 Hwf2].
    apply Nat.eqb_eq in Heq.
    simpl in Hin. apply in_app_or in Hin. destruct Hin as [Hin | Hin].
    + simpl. apply (IH1 Hwf1 y w0 Hin).
    + simpl. rewrite Heq. apply (IH2 Hwf2 y w0 Hin).
  - simpl in Hwf. apply andb_true_iff in Hwf. destruct Hwf as [H12 Heq].
    apply andb_true_iff in H12. destruct H12 as [Hwf1 Hwf2].
    apply Nat.eqb_eq in Heq.
    simpl in Hin. apply in_app_or in Hin. destruct Hin as [Hin | Hin].
    + simpl. apply (IH1 Hwf1 y w0 Hin).
    + simpl. rewrite Heq. apply (IH2 Hwf2 y w0 Hin).
  - simpl in Hwf. apply andb_true_iff in Hwf. destruct Hwf as [H12 Heq].
    apply andb_true_iff in H12. destruct H12 as [Hwf1 Hwf2].
    apply Nat.eqb_eq in Heq.
    simpl in Hin. apply in_app_or in Hin. destruct Hin as [Hin | Hin].
    + simpl. apply (IH1 Hwf1 y w0 Hin).
    + simpl. rewrite Heq. apply (IH2 Hwf2 y w0 Hin).
  - simpl in Hwf. apply andb_true_iff in Hwf. destruct Hwf as [H12 Heq].
    apply andb_true_iff in H12. destruct H12 as [Hwf1 Hwf2].
    apply Nat.eqb_eq in Heq.
    simpl in Hin. apply in_app_or in Hin. destruct Hin as [Hin | Hin].
    + simpl. apply (IH1 Hwf1 y w0 Hin).
    + simpl. rewrite Heq. apply (IH2 Hwf2 y w0 Hin).
  - simpl in Hwf. apply andb_true_iff in Hwf. destruct Hwf as [H12 Heq].
    apply andb_true_iff in H12. destruct H12 as [Hwf1 Hwf2].
    apply Nat.eqb_eq in Heq.
    simpl in Hin. apply in_app_or in Hin. destruct Hin as [Hin | Hin].
    + simpl. apply (IH1 Hwf1 y w0 Hin).
    + simpl. rewrite Heq. apply (IH2 Hwf2 y w0 Hin).
  - simpl. apply (IH Hwf y w0 Hin).
  - simpl. apply (IH Hwf y w0 Hin).
  - simpl. apply (IH Hwf y w0 Hin).
Qed.

Lemma bvc_wf_width_consistent_aux : forall e1 e2,
  bv_wf e1 = true -> bv_wf e2 = true -> bvwidth e1 = bvwidth e2 ->
  forall x w1 w2,
  In (x, w1) (bv_vars e1 ++ bv_vars e2) ->
  In (x, w2) (bv_vars e1 ++ bv_vars e2) -> w1 = w2.
Proof.
  intros e1 e2 Hwf1 Hwf2 Heq x w1 w2 H1 H2.
  apply in_app_or in H1. apply in_app_or in H2.
  destruct H1 as [H1 | H1]; destruct H2 as [H2 | H2].
  - rewrite (bv_wf_width_uniform e1 Hwf1 x w1 H1).
    rewrite (bv_wf_width_uniform e1 Hwf1 x w2 H2). reflexivity.
  - rewrite (bv_wf_width_uniform e1 Hwf1 x w1 H1).
    rewrite (bv_wf_width_uniform e2 Hwf2 x w2 H2). rewrite Heq. reflexivity.
  - rewrite (bv_wf_width_uniform e2 Hwf2 x w1 H1).
    rewrite (bv_wf_width_uniform e1 Hwf1 x w2 H2). rewrite <- Heq. reflexivity.
  - rewrite (bv_wf_width_uniform e2 Hwf2 x w1 H1).
    rewrite (bv_wf_width_uniform e2 Hwf2 x w2 H2). reflexivity.
Qed.

(* On a well-formed constraint the width check always passes: the
   validator is defense-in-depth, not load-bearing. *)
Lemma bvc_wf_width_consistent : forall c,
  bvc_wf c = true -> width_consistent (bvc_vars c) = true.
Proof.
  intros c Hwf. apply width_consistent_complete.
  intros x w1 w2 H1 H2.
  destruct c as [e1 e2|e1 e2|e1 e2]; simpl in Hwf; simpl in H1; simpl in H2;
    apply andb_true_iff in Hwf; destruct Hwf as [Hwf12 Heq];
    apply andb_true_iff in Hwf12; destruct Hwf12 as [Hwf1 Hwf2];
    apply Nat.eqb_eq in Heq;
    apply (bvc_wf_width_consistent_aux e1 e2 Hwf1 Hwf2 Heq x w1 w2 H1 H2).
Qed.

(* Invalid fires exactly on ill-formed inputs. *)
Theorem solve_invalid_iff : forall c,
  solve_constraint c = InvalidResult -> bvc_wf c = false.
Proof.
  intros c Hinv. destruct (solve_invalid_cases c Hinv) as [Hwf | Hwc].
  - exact Hwf.
  - destruct (bvc_wf c) eqn:Ewf.
    + rewrite (bvc_wf_width_consistent c Ewf) in Hwc. discriminate Hwc.
    + reflexivity.
Qed.
