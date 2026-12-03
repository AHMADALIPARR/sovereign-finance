(* SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001 *)
(* Church.v — Part 1: simply-typed lambda calculus, de Bruijn form. *)
(* Types, terms, typing, shift/substitution and their commutation lemmas, *)
(* single-step beta reduction, its closure, Church numerals, preservation. *)
(* Part 2 (separate agent) appends weak normalization. *)

Require Import Bool Lia Arith List.
Import ListNotations.

Inductive ty : Type :=
| TBase : ty
| TArr : ty -> ty -> ty.

Inductive tm : Type :=
| Var : nat -> tm
| Abs : tm -> tm
| App : tm -> tm -> tm.

Inductive has_type : list ty -> tm -> ty -> Prop :=
| T_Var : forall G n T,
    nth_error G n = Some T ->
    has_type G (Var n) T
| T_Abs : forall G t T U,
    has_type (T :: G) t U ->
    has_type G (Abs t) (TArr T U)
| T_App : forall G t1 t2 T U,
    has_type G t1 (TArr T U) ->
    has_type G t2 T ->
    has_type G (App t1 t2) U.

Fixpoint shift (d c : nat) (t : tm) : tm :=
  match t with
  | Var n => if n <? c then Var n else Var (n + d)
  | Abs t' => Abs (shift d (S c) t')
  | App t1 t2 => App (shift d c t1) (shift d c t2)
  end.

Fixpoint subst (j : nat) (s t : tm) : tm :=
  match t with
  | Var n => if n =? j then s else if n <? j then Var n else Var (n - 1)
  | Abs t' => Abs (subst (S j) (shift 1 0 s) t')
  | App t1 t2 => App (subst j s t1) (subst j s t2)
  end.

Lemma shift_zero : forall c t, shift 0 c t = t.
Proof.
  intros c t; revert c; induction t; intros c; simpl.
  - destruct (n <? c) eqn:E; [ reflexivity | rewrite Nat.add_0_r; reflexivity ].
  - rewrite IHt; reflexivity.
  - rewrite IHt1, IHt2; reflexivity.
Qed.

Lemma shift_shift : forall d e c t,
  shift d c (shift e c t) = shift (d + e) c t.
Proof.
  intros d e c t; revert c; induction t; intros c.
  - destruct (n <? c) eqn:E1; simpl.
    + rewrite E1. simpl. rewrite E1. reflexivity.
    + destruct (n + e <? c) eqn:E2.
      * apply Nat.ltb_lt in E2. apply Nat.ltb_ge in E1. exfalso. lia.
      * rewrite E1. simpl. rewrite E2. f_equal. lia.
  - simpl. rewrite IHt; reflexivity.
  - simpl. rewrite IHt1, IHt2; reflexivity.
Qed.

Lemma shift_comm : forall d e c1 c2 t,
  c1 <= c2 ->
  shift d (c2 + e) (shift e c1 t) = shift e c1 (shift d c2 t).
Proof.
  intros d e c1 c2 t H; revert c1 c2 H; induction t; intros c1 c2 H.
  - destruct (n <? c1) eqn:E1.
    + assert (Hlt1 : n < c1) by (apply Nat.ltb_lt; exact E1).
      assert (Hc2 : n <? c2 = true) by (apply Nat.ltb_lt; lia).
      assert (Hc2e : n <? c2 + e = true) by (apply Nat.ltb_lt; lia).
      cbn [shift]. rewrite E1, Hc2. cbn [shift]. rewrite Hc2e, E1. reflexivity.
    + assert (Hge1 : c1 <= n) by (apply Nat.ltb_ge; exact E1).
      destruct (n <? c2) eqn:E2.
      * assert (Hlt2 : n < c2) by (apply Nat.ltb_lt; exact E2).
        assert (Hne : n + e <? c2 + e = true) by (apply Nat.ltb_lt; lia).
        cbn [shift]. rewrite E1, E2. cbn [shift]. rewrite Hne, E1. reflexivity.
      * assert (Hge2 : c2 <= n) by (apply Nat.ltb_ge; exact E2).
        assert (Hne : n + e <? c2 + e = false) by (apply Nat.ltb_ge; lia).
        assert (Hnd : n + d <? c1 = false) by (apply Nat.ltb_ge; lia).
        cbn [shift]. rewrite E1, E2. cbn [shift]. rewrite Hne, Hnd. f_equal. lia.
  - simpl. replace (S (c2 + e)) with (S c2 + e) by lia.
    rewrite IHt by lia. reflexivity.
  - simpl. rewrite IHt1 by lia. rewrite IHt2 by lia. reflexivity.
Qed.

Lemma subst_shift : forall t j s, subst j s (shift 1 j t) = t.
Proof.
  intros t; induction t; intros j s.
  - destruct (n <? j) eqn:E1.
    + assert (Hlt : n < j) by (apply Nat.ltb_lt; exact E1).
      assert (Hne : n =? j = false) by (apply Nat.eqb_neq; lia).
      cbn [shift]. rewrite E1. cbn [subst]. rewrite Hne, E1. reflexivity.
    + assert (Hge : j <= n) by (apply Nat.ltb_ge; exact E1).
      assert (Hne : n + 1 =? j = false) by (apply Nat.eqb_neq; lia).
      assert (Hlt : n + 1 <? j = false) by (apply Nat.ltb_ge; lia).
      cbn [shift]. rewrite E1. cbn [subst]. rewrite Hne, Hlt. f_equal. lia.
  - cbn [shift subst]. rewrite IHt. reflexivity.
  - cbn [shift subst]. rewrite IHt1, IHt2. reflexivity.
Qed.

Lemma shift_subst : forall j s t d c,
  c <= j ->
  shift d c (subst j s t) = subst (j + d) (shift d c s) (shift d c t).
Proof.
  intros j s t d c H; revert j s d c H; induction t; intros j s d c H.
  - destruct (n =? j) eqn:E1.
    + assert (Heq : n = j) by (apply Nat.eqb_eq; exact E1). subst n.
      assert (Hjc : j <? c = false) by (apply Nat.ltb_ge; lia).
      cbn [subst]. rewrite E1. cbn [shift]. rewrite Hjc.
      cbn [subst]. rewrite Nat.eqb_refl. reflexivity.
    + assert (Hne : n <> j) by (apply Nat.eqb_neq; exact E1).
      destruct (n <? j) eqn:E2.
      * assert (Hlt : n < j) by (apply Nat.ltb_lt; exact E2).
        assert (Hnejd : n =? j + d = false) by (apply Nat.eqb_neq; lia).
        assert (Hltjd : n <? j + d = true) by (apply Nat.ltb_lt; lia).
        destruct (n <? c) eqn:E3.
        -- assert (Hltc : n < c) by (apply Nat.ltb_lt; exact E3).
           cbn [subst]. rewrite E1, E2. cbn [shift]. rewrite E3.
           cbn [subst]. rewrite Hnejd, Hltjd. reflexivity.
        -- assert (Hgec : c <= n) by (apply Nat.ltb_ge; exact E3).
           assert (Hneqd : n + d =? j + d = false) by (apply Nat.eqb_neq; lia).
           assert (Hnd : n + d <? j + d = true) by (apply Nat.ltb_lt; lia).
           cbn [subst]. rewrite E1, E2. cbn [shift]. rewrite E3.
           cbn [subst]. rewrite Hneqd, Hnd. reflexivity.
      * assert (Hge : j <= n) by (apply Nat.ltb_ge; exact E2).
        assert (Hgt : j < n) by lia.
        assert (Hnd : n <? c = false) by (apply Nat.ltb_ge; lia).
        assert (Hneqd : n + d =? j + d = false) by (apply Nat.eqb_neq; lia).
        assert (Hltd : n + d <? j + d = false) by (apply Nat.ltb_ge; lia).
        destruct (n - 1 <? c) eqn:E3.
        -- assert (Hltc : n - 1 < c) by (apply Nat.ltb_lt; exact E3).
           cbn [subst]. rewrite E1, E2. cbn [shift]. rewrite E3, Hnd.
           cbn [subst]. rewrite Hneqd, Hltd. f_equal. lia.
        -- assert (Hgec : c <= n - 1) by (apply Nat.ltb_ge; exact E3).
           cbn [subst]. rewrite E1, E2. cbn [shift]. rewrite E3, Hnd.
           cbn [subst]. rewrite Hneqd, Hltd. f_equal. lia.
  - cbn [subst shift]. f_equal.
    rewrite IHt by lia.
    replace (S j + d) with (S (j + d)) by lia.
    assert (Hsc : shift d (S c) (shift 1 0 s) = shift 1 0 (shift d c s)).
    { replace (S c) with (c + 1) by lia. apply shift_comm. lia. }
    rewrite Hsc. reflexivity.
  - cbn [subst shift]. rewrite IHt1 by lia. rewrite IHt2 by lia. reflexivity.
Qed.

Lemma typing_var_inv : forall G n T,
  has_type G (Var n) T -> nth_error G n = Some T.
Proof.
  intros G n T H. inversion H; subst; assumption.
Qed.

Lemma typing_abs_inv : forall G t T,
  has_type G (Abs t) T ->
  exists T1 T2, T = TArr T1 T2 /\ has_type (T1 :: G) t T2.
Proof.
  intros G t T H. inversion H; subst.
  eexists; eexists; split; [ reflexivity | assumption ].
Qed.

Lemma typing_app_inv : forall G t1 t2 T,
  has_type G (App t1 t2) T ->
  exists T0, has_type G t1 (TArr T0 T) /\ has_type G t2 T0.
Proof.
  intros G t1 t2 T H. inversion H; subst.
  eexists; split; eassumption.
Qed.

Lemma shift_typing_gen : forall G1 G2 t T V,
  has_type (G1 ++ G2) t T ->
  has_type (G1 ++ V :: G2) (shift 1 (length G1) t) T.
Proof.
  intros G1 G2 t T V H.
  remember (G1 ++ G2) as G eqn:EG.
  revert G1 G2 EG.
  induction H as [G0 n T0 Hn | G0 t0 T0 U0 Ht IH | G0 t1 t2 T0 U0 H1 IH1 H2 IH2];
    intros G1 G2 EG; subst G0.
  - destruct (n <? length G1) eqn:E1.
    + assert (Hlt : n < length G1) by (apply Nat.ltb_lt; exact E1).
      cbn [shift]. rewrite E1.
      apply T_Var.
      rewrite nth_error_app1 by lia.
      rewrite nth_error_app1 in Hn by lia.
      exact Hn.
    + assert (Hge : length G1 <= n) by (apply Nat.ltb_ge; exact E1).
      cbn [shift]. rewrite E1.
      apply T_Var.
      rewrite nth_error_app2 by lia.
      replace (n + 1 - length G1) with (S (n - length G1)) by lia.
      simpl.
      rewrite nth_error_app2 in Hn by lia.
      exact Hn.
  - apply T_Abs. simpl.
    apply (IH (T0 :: G1) G2). simpl. reflexivity.
  - simpl. apply T_App with (T := T0).
    + apply (IH1 G1 G2). reflexivity.
    + apply (IH2 G1 G2). reflexivity.
Qed.

Lemma shift_typing_prefix : forall G1 G2 s T,
  has_type G2 s T ->
  has_type (G1 ++ G2) (shift (length G1) 0 s) T.
Proof.
  induction G1 as [| V G1 IH]; intros G2 s T H.
  - simpl. rewrite shift_zero. exact H.
  - assert (Hsh : shift (S (length G1)) 0 s = shift 1 0 (shift (length G1) 0 s)).
    { replace (S (length G1)) with (1 + length G1) by lia.
      rewrite <- shift_shift. reflexivity. }
    simpl. rewrite Hsh.
    apply shift_typing_gen with (G1 := []) (G2 := G1 ++ G2).
    apply IH. exact H.
Qed.

Lemma subst_typing_gen : forall G1 G2 t s T U,
  has_type (G1 ++ T :: G2) t U ->
  has_type G2 s T ->
  has_type (G1 ++ G2) (subst (length G1) (shift (length G1) 0 s) t) U.
Proof.
  intros G1 G2 t s T U H1 H2.
  remember (G1 ++ T :: G2) as G eqn:EG.
  revert G1 G2 H2 EG.
  induction H1 as [G0 n U0 Hn | G0 t0 T0 U0 Ht IH | G0 t1 t2 T0 U0 Ha IH1 Hb IH2];
    intros G1 G2 H2 EG; subst G0.
  - destruct (n =? length G1) eqn:E1.
    + assert (Heq : n = length G1) by (apply Nat.eqb_eq; exact E1). subst n.
      cbn [subst]. rewrite Nat.eqb_refl.
      rewrite nth_error_app2 in Hn by lia.
      replace (length G1 - length G1) with 0 in Hn by lia.
      simpl in Hn. injection Hn as HU. subst U0.
      apply shift_typing_prefix. exact H2.
    + assert (Hne : n <> length G1) by (apply Nat.eqb_neq; exact E1).
      destruct (n <? length G1) eqn:E2.
      * assert (Hlt : n < length G1) by (apply Nat.ltb_lt; exact E2).
        cbn [subst]. rewrite E1, E2.
        apply T_Var.
        rewrite nth_error_app1 by lia.
        rewrite nth_error_app1 in Hn by lia.
        exact Hn.
      * assert (Hge : length G1 <= n) by (apply Nat.ltb_ge; exact E2).
        cbn [subst]. rewrite E1, E2.
        apply T_Var.
        rewrite nth_error_app2 by lia.
        rewrite nth_error_app2 in Hn by lia.
        replace (n - length G1) with (S (n - 1 - length G1)) in Hn by lia.
        simpl in Hn. exact Hn.
  - cbn [subst]. f_equal.
    apply T_Abs.
    replace (shift 1 0 (shift (length G1) 0 s)) with (shift (S (length G1)) 0 s).
    2: { replace (S (length G1)) with (1 + length G1) by lia.
         rewrite <- (shift_shift 1 (length G1) 0 s). reflexivity. }
    apply (IH (T0 :: G1) G2 H2). simpl. reflexivity.
  - cbn [subst]. apply T_App with (T := T0).
    + apply (IH1 G1 G2 H2). reflexivity.
    + apply (IH2 G1 G2 H2). reflexivity.
Qed.

Lemma subst_typing : forall G t s T U,
  has_type (T :: G) t U ->
  has_type G s T ->
  has_type G (subst 0 s t) U.
Proof.
  intros G t s T U H1 H2.
  replace (subst 0 s t) with
    (subst (length (@nil ty)) (shift (length (@nil ty)) 0 s) t).
  2: { simpl. rewrite shift_zero. reflexivity. }
  apply (subst_typing_gen [] G t s T U).
  - simpl. exact H1.
  - exact H2.
Qed.

Inductive step : tm -> tm -> Prop :=
| S_Beta : forall t s,
    step (App (Abs t) s) (subst 0 s t)
| S_Abs : forall t t',
    step t t' ->
    step (Abs t) (Abs t')
| S_App1 : forall t1 t1' t2,
    step t1 t1' ->
    step (App t1 t2) (App t1' t2)
| S_App2 : forall t1 t2 t2',
    step t2 t2' ->
    step (App t1 t2) (App t1 t2').

Inductive multi : tm -> tm -> Prop :=
| multi_refl : forall t,
    multi t t
| multi_step : forall t t',
    step t t' ->
    multi t t'
| multi_trans : forall t t' t'',
    multi t t' ->
    multi t' t'' ->
    multi t t''.

Definition is_normal (t : tm) : Prop := ~ exists t', step t t'.

Fixpoint church_aux (n : nat) : tm :=
  match n with
  | 0 => Var 0
  | S k => App (Var 1) (church_aux k)
  end.

Definition church (n : nat) : tm := Abs (Abs (church_aux n)).

Lemma church_aux_type : forall n,
  has_type [TBase; TArr TBase TBase] (church_aux n) TBase.
Proof.
  induction n; simpl.
  - apply T_Var. reflexivity.
  - apply T_App with (T := TBase).
    + apply T_Var. reflexivity.
    + exact IHn.
Qed.

Lemma church_type : forall n,
  has_type [] (church n) (TArr (TArr TBase TBase) (TArr TBase TBase)).
Proof.
  intros n. unfold church. apply T_Abs. apply T_Abs. apply church_aux_type.
Qed.

Lemma preservation : forall G t t' T,
  has_type G t T -> step t t' -> has_type G t' T.
Proof.
  intros G t t' T Ht Hs. revert G T Ht.
  induction Hs as [t s | t t' H IH | t1 t1' t2 H IH | t1 t2 t2' H IH];
    intros G T Ht.
  - destruct (typing_app_inv _ _ _ _ Ht) as [T0 [Habs Hs']].
    destruct (typing_abs_inv _ _ _ Habs) as [T1 [T2 [Heq Ht0]]].
    injection Heq as Heq1 Heq2. subst T1. subst T2.
    eapply subst_typing; eassumption.
  - destruct (typing_abs_inv _ _ _ Ht) as [T1 [T2 [Heq Ht0]]].
    subst T.
    apply T_Abs. apply (IH (T1 :: G) T2 Ht0).
  - destruct (typing_app_inv _ _ _ _ Ht) as [T0 [H1 H2]].
    apply T_App with (T := T0).
    + apply (IH G (TArr T0 T) H1).
    + exact H2.
  - destruct (typing_app_inv _ _ _ _ Ht) as [T0 [H1 H2]].
    apply T_App with (T := T0).
    + exact H1.
    + apply (IH G T0 H2).
Qed.

(* Part 2: weak normalization (Tait logical relations). *)
(* Environments as functions nat -> tm. L j e inserts a binder at position j *)
(* (free variables >= j shift by 1, position j stays the new binder); C j s e *)
(* replaces position j by s. subst_env applies an environment in parallel. *)

Definition env := nat -> tm.

Definition L (j : nat) (e : env) : env :=
  fun n => if n <? j then shift 1 j (e n)
           else if n =? j then Var n
           else shift 1 j (e (pred n)).

Definition C (j : nat) (s : tm) (e : env) : env :=
  fun n => if n <? j then e n
           else if n =? j then s
           else e (pred n).

Fixpoint subst_env (e : env) (t : tm) : tm :=
  match t with
  | Var n => e n
  | Abs t' => Abs (subst_env (L 0 e) t')
  | App t1 t2 => App (subst_env e t1) (subst_env e t2)
  end.

Lemma subst_env_ext : forall e1 e2 t,
  (forall n, e1 n = e2 n) -> subst_env e1 t = subst_env e2 t.
Proof.
  intros e1 e2 t; revert e1 e2; induction t; intros e1 e2 H; simpl.
  - apply H.
  - f_equal. apply IHt. intros n. unfold L.
    destruct (n <? 0) eqn:E1.
    + apply Nat.ltb_lt in E1. lia.
    + destruct (n =? 0) eqn:E2.
      * reflexivity.
      * f_equal. apply H.
  - f_equal; [ apply IHt1 | apply IHt2 ]; intros n; apply H.
Qed.

Lemma shift_var_ge : forall d c n,
  c <= n -> shift d c (Var n) = Var (n + d).
Proof.
  intros d c n H. simpl. destruct (n <? c) eqn:E.
  - apply Nat.ltb_lt in E. lia.
  - reflexivity.
Qed.

Lemma L_0_0 : forall e, L 0 e 0 = Var 0.
Proof. intros. reflexivity. Qed.

Lemma L_0_S : forall e k, L 0 e (S k) = shift 1 0 (e k).
Proof. intros. reflexivity. Qed.

Lemma L_j : forall j e k,
  L j e k = if k <? j then shift 1 j (e k)
            else if k =? j then Var k
            else shift 1 j (e (pred k)).
Proof. intros. unfold L. reflexivity. Qed.

Lemma L_S : forall j e k,
  L (S j) e (S k) = if k <? j then shift 1 (S j) (e (S k))
                    else if k =? j then Var (S k)
                    else shift 1 (S j) (e k).
Proof. intros. unfold L. simpl. reflexivity. Qed.

Lemma L_0_L : forall j e n,
  L 0 (L j e) n = L (S j) (L 0 e) n.
Proof.
  intros j e n. destruct n as [|k].
  - reflexivity.
  - rewrite (L_0_S (L j e) k). rewrite L_S. rewrite (L_j j e k).
    rewrite (L_0_S e k).
    destruct (k <? j) eqn:E1.
    + apply Nat.ltb_lt in E1.
      replace (S j) with (j + 1) by lia.
      symmetry. apply shift_comm. lia.
    + destruct (k =? j) eqn:E2.
      * apply Nat.eqb_eq in E2. subst k.
        rewrite shift_var_ge by lia. rewrite Nat.add_1_r. reflexivity.
      * apply Nat.ltb_ge in E1. apply Nat.eqb_neq in E2.
        destruct k as [|k'].
        -- exfalso. lia.
        -- rewrite (L_0_S e k'). simpl.
           replace (S j) with (j + 1) by lia.
           symmetry. apply shift_comm. lia.
Qed.

Lemma subst_env_var : forall e n, subst_env e (Var n) = e n.
Proof. intros. reflexivity. Qed.

Lemma subst_env_abs : forall e t,
  subst_env e (Abs t) = Abs (subst_env (L 0 e) t).
Proof. intros. reflexivity. Qed.

Lemma subst_env_app : forall e t1 t2,
  subst_env e (App t1 t2) = App (subst_env e t1) (subst_env e t2).
Proof. intros. reflexivity. Qed.

Lemma subst_abs : forall j s t,
  subst j s (Abs t) = Abs (subst (S j) (shift 1 0 s) t).
Proof. intros. reflexivity. Qed.

Lemma subst_app : forall j s t1 t2,
  subst j s (App t1 t2) = App (subst j s t1) (subst j s t2).
Proof. intros. reflexivity. Qed.

Lemma C_S_L0 : forall j s e n,
  C (S j) (shift 1 0 s) (L 0 e) n = L 0 (C j s e) n.
Proof.
  intros j s e n. destruct n as [|k].
  - reflexivity.
  - rewrite (L_0_S (C j s e) k). unfold C. simpl.
    change (S k <? S j) with (k <? j).
    destruct (k <? j) eqn:E1.
    + rewrite (L_0_S e k). reflexivity.
    + destruct (k =? j) eqn:E2.
      * reflexivity.
      * apply Nat.ltb_ge in E1. apply Nat.eqb_neq in E2.
        destruct k as [|k'].
        -- exfalso. lia.
        -- rewrite (L_0_S e k'). simpl. reflexivity.
Qed.

Lemma subst_env_subst : forall j s e t,
  subst j s (subst_env (L j e) t) = subst_env (C j s e) t.
Proof.
  intros j s e t; revert j s e; induction t; intros j s e.
  - rewrite (subst_env_var (L j e) n). rewrite (subst_env_var (C j s e) n).
    rewrite (L_j j e n). unfold C.
    destruct (n <? j) eqn:E1.
    + apply subst_shift.
    + destruct (n =? j) eqn:E2.
      * apply Nat.eqb_eq in E2. subst n.
        simpl. rewrite Nat.eqb_refl. reflexivity.
      * apply subst_shift.
  - rewrite subst_env_abs. rewrite subst_abs. rewrite subst_env_abs.
    f_equal.
    rewrite (subst_env_ext (L 0 (L j e)) (L (S j) (L 0 e)) t
              (fun n => L_0_L j e n)).
    rewrite (IHt (S j) (shift 1 0 s) (L 0 e)).
    rewrite (subst_env_ext (C (S j) (shift 1 0 s) (L 0 e)) (L 0 (C j s e)) t
              (fun n => C_S_L0 j s e n)).
    reflexivity.
  - rewrite subst_env_app. rewrite subst_app. rewrite subst_env_app.
    rewrite (IHt1 j s e). rewrite (IHt2 j s e). reflexivity.
Qed.

Lemma multi_App1 : forall t1 t1' t2,
  multi t1 t1' -> multi (App t1 t2) (App t1' t2).
Proof.
  intros t1 t1' t2 H. induction H.
  - apply multi_refl.
  - apply multi_step. apply S_App1. exact H.
  - eapply multi_trans; eauto.
Qed.

Lemma multi_App2 : forall t1 t2 t2',
  multi t2 t2' -> multi (App t1 t2) (App t1 t2').
Proof.
  intros t1 t2 t2' H. induction H.
  - apply multi_refl.
  - apply multi_step. apply S_App2. exact H.
  - eapply multi_trans; eauto.
Qed.

Lemma multi_Abs : forall t t',
  multi t t' -> multi (Abs t) (Abs t').
Proof.
  intros t t' H. induction H.
  - apply multi_refl.
  - apply multi_step. apply S_Abs. exact H.
  - eapply multi_trans; eauto.
Qed.

Lemma step_var_inv : forall n t', step (Var n) t' -> False.
Proof. intros n t' H. inversion H. Qed.

Lemma is_normal_var : forall n, is_normal (Var n).
Proof.
  intros n [t' H]. exfalso. eapply step_var_inv. exact H.
Qed.

Lemma is_normal_abs : forall t, is_normal t -> is_normal (Abs t).
Proof.
  intros t Hn [t' Hs]. inversion Hs; subst.
  apply Hn. eexists. eassumption.
Qed.

Lemma is_normal_app_var : forall n s,
  is_normal s -> is_normal (App (Var n) s).
Proof.
  intros n s Hs [t' Hstep]. inversion Hstep; subst.
  - exfalso. eapply step_var_inv. eassumption.
  - apply Hs. eexists. eassumption.
Qed.

(* Reducibility (Tait). The base case is weak normalization (existence of a *)
(* normal form); the arrow case adds closure under application. The first *)
(* conjunct at arrow types makes normalization immediate (red_normalizes). *)
(* Only the backward closure (red_step_back) is needed for weak *)
(* normalization; forward closure would need confluence and is not proved. *)

Fixpoint Red (T : ty) (t : tm) : Prop :=
  match T with
  | TBase => exists t', multi t t' /\ is_normal t'
  | TArr A B => (exists t', multi t t' /\ is_normal t') /\
                (forall s, Red A s -> Red B (App t s))
  end.

Lemma red_step_back : forall T t t', step t t' -> Red T t' -> Red T t.
Proof.
  intros T. induction T as [|A IHA B IHB]; intros t t' Hstep HRed; simpl in *.
  - destruct HRed as [t'' [Hm Hn]]. exists t''.
    split; [ | exact Hn].
    eapply multi_trans; [ apply multi_step; exact Hstep | exact Hm ].
  - destruct HRed as [[t'' [Hm Hn]] HApp].
    split.
    + exists t''. split; [ | exact Hn].
      eapply multi_trans; [ apply multi_step; exact Hstep | exact Hm ].
    + intros s Hs. eapply IHB.
      * apply S_App1. exact Hstep.
      * apply HApp. exact Hs.
Qed.

(* Neutral terms: variables applied to normal arguments. They never head a *)
(* beta redex, so they are normal when their arguments are. *)

Inductive neutral : tm -> Prop :=
| N_Var : forall n, neutral (Var n)
| N_App : forall t1 t2, neutral t1 -> is_normal t2 -> neutral (App t1 t2).

Lemma neutral_not_abs : forall t w, neutral t -> t <> Abs w.
Proof. intros t w H. induction H; discriminate. Qed.

Lemma neutral_app_normal : forall t1 t2,
  neutral t1 -> is_normal t1 -> is_normal t2 -> is_normal (App t1 t2).
Proof.
  intros t1 t2 Hneu Hn1 Hn2 [t' Hstep]. inversion Hstep; subst.
  - inversion Hneu.
  - apply Hn1. eexists. eassumption.
  - apply Hn2. eexists. eassumption.
Qed.

Lemma neutral_normal : forall t, neutral t -> is_normal t.
Proof.
  intros t H. induction H as [n | t1 t2 Hneu IH Hn2].
  - apply is_normal_var.
  - eapply neutral_app_normal; [ exact Hneu | exact IH | exact Hn2 ].
Qed.

Lemma fold_neutral : forall args t,
  neutral t -> (forall a, In a args -> is_normal a) ->
  neutral (fold_left App args t).
Proof.
  intros args t; revert t; induction args as [|a args IH]; intros t Hneu Hnorm.
  - exact Hneu.
  - simpl. apply IH.
    + apply N_App; [ exact Hneu | apply Hnorm; left; reflexivity ].
    + intros a' Hin. apply Hnorm. right. exact Hin.
Qed.

Lemma fold_snoc : forall args u t,
  fold_left App (args ++ [u]) t = App (fold_left App args t) u.
Proof. intros args u t. rewrite fold_left_app. reflexivity. Qed.

Lemma red_normalizes : forall T t,
  Red T t -> exists t', multi t t' /\ is_normal t'.
Proof.
  intros T t H. destruct T; simpl in H.
  - exact H.
  - destruct H as [Hnorm _]. exact Hnorm.
Qed.

Lemma multi_fold : forall args args' t t',
  Forall2 multi args args' -> multi t t' ->
  multi (fold_left App args t) (fold_left App args' t').
Proof.
  intros args args' t t' H2 Hm. revert t t' Hm.
  induction H2 as [|a a' args args' Haa H2 IH]; intros t t' Hm.
  - simpl. exact Hm.
  - simpl. apply IH.
    eapply multi_trans.
    + apply multi_App1. exact Hm.
    + apply multi_App2. exact Haa.
Qed.

Lemma normal_forms : forall args,
  (forall a, In a args -> exists a', multi a a' /\ is_normal a') ->
  exists args', Forall2 multi args args' /\ (forall a', In a' args' -> is_normal a').
Proof.
  intros args; induction args as [|a args IH]; intros H.
  - exists []. split.
    + apply Forall2_nil.
    + intros a' H'. destruct H'.
  - destruct (H a (or_introl eq_refl)) as [a' [Hm Hn]].
    destruct (IH (fun a' Hin => H a' (or_intror Hin))) as [args' [H2 Hnorm]].
    exists (a' :: args'). split.
    + apply Forall2_cons; assumption.
    + intros a'' [Heq | Hin].
      * subst a''. exact Hn.
      * apply Hnorm. exact Hin.
Qed.

Lemma red_neutral : forall B t args,
  neutral t -> (forall a, In a args -> exists A, Red A a) ->
  Red B (fold_left App args t).
Proof.
  intros B. induction B as [|C IHC D IHD]; intros t args Hneu Hred; simpl.
  - assert (Hnf : forall a, In a args -> exists a', multi a a' /\ is_normal a').
    { intros a Ha. destruct (Hred a Ha) as [A HA].
      exact (red_normalizes A a HA). }
    destruct (normal_forms args Hnf) as [args' [H2 Hnorm]].
    exists (fold_left App args' t). split.
    + eapply multi_fold; [ exact H2 | apply multi_refl ].
    + apply neutral_normal. apply fold_neutral; [ exact Hneu | exact Hnorm ].
  - assert (Hnf : forall a, In a args -> exists a', multi a a' /\ is_normal a').
    { intros a Ha. destruct (Hred a Ha) as [A HA].
      exact (red_normalizes A a HA). }
    destruct (normal_forms args Hnf) as [args' [H2 Hnorm]].
    split.
    + exists (fold_left App args' t). split.
      * eapply multi_fold; [ exact H2 | apply multi_refl ].
      * apply neutral_normal. apply fold_neutral; [ exact Hneu | exact Hnorm ].
    + intros u Hu. rewrite <- fold_snoc.
      apply IHD.
      * exact Hneu.
      * intros a Ha. destruct (in_app_or args [u] a Ha) as [Hin | Hin].
        -- apply Hred. exact Hin.
        -- destruct Hin as [Heq | Hnil].
           ++ subst a. exists C. exact Hu.
           ++ destruct Hnil.
Qed.

Lemma red_var : forall T n, Red T (Var n).
Proof.
  intros T n.
  replace (Var n) with (fold_left App [] (Var n)) by reflexivity.
  apply red_neutral.
  - apply N_Var.
  - intros a Ha. destruct Ha.
Qed.
