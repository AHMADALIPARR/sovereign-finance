(* SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001 *)
(* ChurchArith.v — Part A: Church numeral arithmetic combinators, *)
(* their STLC typing, and decode. Part B (separate agent) adds *)
(* reduction correctness (add_correct, mul_correct, exp_correct). *)

Require Import Church.
Require Import List.
Import ListNotations.

(* lam m. lam n. lam f. lam x. m f (n f x). *)
Definition church_add : tm :=
  Abs (Abs (Abs (Abs
    (App (App (Var 3) (Var 1))
         (App (App (Var 2) (Var 1)) (Var 0)))))).

(* lam m. lam n. lam f. m (n f). *)
Definition church_mul : tm :=
  Abs (Abs (Abs (App (Var 2) (App (Var 1) (Var 0))))).

(* lam m. lam n. n m. *)
(* The exponent (Var 0, innermost binder) is applied to the base *)
(* (Var 1); App (Var 1) (Var 0) would compute n ^ m instead. *)
Definition church_exp : tm :=
  Abs (Abs (App (Var 0) (Var 1))).

Definition encode : nat -> tm := church.

Lemma church_add_type :
  has_type [] church_add
    (TArr (TArr (TArr TBase TBase) (TArr TBase TBase))
          (TArr (TArr (TArr TBase TBase) (TArr TBase TBase))
                (TArr (TArr TBase TBase) (TArr TBase TBase)))).
Proof.
  unfold church_add.
  apply T_Abs. apply T_Abs. apply T_Abs. apply T_Abs.
  apply T_App with (T := TBase).
  - apply T_App with (T := TArr TBase TBase).
    + apply T_Var. reflexivity.
    + apply T_Var. reflexivity.
  - apply T_App with (T := TBase).
    + apply T_App with (T := TArr TBase TBase).
      * apply T_Var. reflexivity.
      * apply T_Var. reflexivity.
    + apply T_Var. reflexivity.
Qed.

Lemma church_mul_type :
  has_type [] church_mul
    (TArr (TArr (TArr TBase TBase) (TArr TBase TBase))
          (TArr (TArr (TArr TBase TBase) (TArr TBase TBase))
                (TArr (TArr TBase TBase) (TArr TBase TBase)))).
Proof.
  unfold church_mul.
  apply T_Abs. apply T_Abs. apply T_Abs.
  apply T_App with (T := TArr TBase TBase).
  - apply T_Var. reflexivity.
  - apply T_App with (T := TArr TBase TBase).
    + apply T_Var. reflexivity.
    + apply T_Var. reflexivity.
Qed.

(* Exponentiation is NOT typable at Church-nat -> Church-nat -> *)
(* Church-nat in STLC (the exponent must iterate at a higher type). *)
(* Correct type: base at Church-nat, exponent a Church numeral over *)
(* base type Church-nat, i.e. TArr Church-nat Church-nat. *)
Lemma church_exp_type :
  has_type [] church_exp
    (TArr (TArr (TArr TBase TBase) (TArr TBase TBase))
          (TArr (TArr (TArr (TArr TBase TBase) (TArr TBase TBase))
                      (TArr (TArr TBase TBase) (TArr TBase TBase)))
                (TArr (TArr TBase TBase) (TArr TBase TBase)))).
Proof.
  unfold church_exp.
  apply T_Abs. apply T_Abs.
  apply T_App with (T := TArr (TArr TBase TBase) (TArr TBase TBase)).
  - apply T_Var. reflexivity.
  - apply T_Var. reflexivity.
Qed.

(* Generalization of church_aux_type / church_type in Church.v to an *)
(* arbitrary base type A; the exponent numeral in church_exp_type *)
(* lives at A := Church-nat. *)
Lemma church_aux_type_gen : forall (A : ty) (n : nat),
  has_type [A; TArr A A] (church_aux n) A.
Proof.
  intros A n; induction n; simpl.
  - apply T_Var. reflexivity.
  - apply T_App with (T := A).
    + apply T_Var. reflexivity.
    + exact IHn.
Qed.

Lemma church_type_gen : forall (A : ty) (n : nat),
  has_type [] (church n) (TArr (TArr A A) (TArr A A)).
Proof.
  intros A n. unfold church. apply T_Abs. apply T_Abs.
  apply church_aux_type_gen.
Qed.

(* Count the f-applications in a numeral body in normal form: *)
(* Var 0 is 0, App (Var 1) t is S (count t), anything else fails. *)
Fixpoint count (t : tm) : option nat :=
  match t with
  | Var 0 => Some 0
  | App (Var 1) t' =>
      match count t' with
      | Some k => Some (S k)
      | None => None
      end
  | _ => None
  end.

Definition decode (t : tm) : option nat :=
  match t with
  | Abs (Abs b) => count b
  | _ => None
  end.

Lemma count_church_aux : forall n,
  count (church_aux n) = Some n.
Proof.
  induction n; simpl.
  - reflexivity.
  - rewrite IHn. reflexivity.
Qed.

Lemma decode_church : forall n,
  decode (church n) = Some n.
Proof.
  intros n. unfold decode, church. apply count_church_aux.
Qed.
Require Import Arith Lia.

(* Part B development: iterated application and multi congruences. *)

Fixpoint iter (n : nat) (f x : tm) : tm :=
  match n with
  | 0 => x
  | S k => App f (iter k f x)
  end.

Lemma iter_church_aux : forall n,
  iter n (Var 1) (Var 0) = church_aux n.
Proof.
  induction n; simpl.
  - reflexivity.
  - rewrite IHn. reflexivity.
Qed.

Lemma iter_app : forall n m f x,
  iter n f (iter m f x) = iter (n + m) f x.
Proof.
  induction n; intros m f x; simpl.
  - reflexivity.
  - rewrite IHn. reflexivity.
Qed.

Lemma multi_Abs : forall t t',
  multi t t' -> multi (Abs t) (Abs t').
Proof.
  intros t t' H; induction H as [| t t' Hs | t t' t'' H1 IH1 H2 IH2].
  - apply multi_refl.
  - apply multi_step. apply S_Abs. exact Hs.
  - eapply multi_trans; eassumption.
Qed.

Lemma multi_App1 : forall t1 t1' t2,
  multi t1 t1' -> multi (App t1 t2) (App t1' t2).
Proof.
  intros t1 t1' t2 H; induction H as [| t t' Hs | t t' t'' H1 IH1 H2 IH2].
  - apply multi_refl.
  - apply multi_step. apply S_App1. exact Hs.
  - eapply multi_trans; eassumption.
Qed.

Lemma multi_App2 : forall t1 t2 t2',
  multi t2 t2' -> multi (App t1 t2) (App t1 t2').
Proof.
  intros t1 t2 t2' H; induction H as [| t t' Hs | t t' t'' H1 IH1 H2 IH2].
  - apply multi_refl.
  - apply multi_step. apply S_App2. exact Hs.
  - eapply multi_trans; eassumption.
Qed.

Lemma multi_iter2 : forall n f x x',
  multi x x' -> multi (iter n f x) (iter n f x').
Proof.
  induction n; intros f x x' H; simpl.
  - exact H.
  - apply multi_App2. apply IHn. exact H.
Qed.

Lemma shift_church_aux : forall n d c,
  2 <= c -> shift d c (church_aux n) = church_aux n.
Proof.
  induction n; intros d c Hc; cbn [shift church_aux].
  - assert (E : (0 <? c) = true) by (apply Nat.ltb_lt; lia).
    rewrite E. reflexivity.
  - assert (E : (1 <? c) = true) by (apply Nat.ltb_lt; lia).
    rewrite E. rewrite IHn by lia. reflexivity.
Qed.

Lemma shift_church : forall n d c,
  shift d c (church n) = church n.
Proof.
  intros n d c. unfold church. cbn [shift].
  rewrite shift_church_aux by lia. reflexivity.
Qed.

Lemma subst_aux_high : forall n j s,
  2 <= j -> subst j s (church_aux n) = church_aux n.
Proof.
  induction n; intros j s Hj; cbn [subst church_aux].
  - assert (E1 : (0 =? j) = false) by (apply Nat.eqb_neq; lia).
    assert (E2 : (0 <? j) = true) by (apply Nat.ltb_lt; lia).
    rewrite E1, E2. reflexivity.
  - assert (E1 : (1 =? j) = false) by (apply Nat.eqb_neq; lia).
    assert (E2 : (1 <? j) = true) by (apply Nat.ltb_lt; lia).
    rewrite E1, E2. rewrite IHn by lia. reflexivity.
Qed.

Lemma subst_church : forall n j s,
  subst j s (church n) = church n.
Proof.
  intros n j s. unfold church. cbn [subst].
  assert (H2 : 2 <= S (S j)) by lia.
  rewrite (subst_aux_high n (S (S j)) _ H2). reflexivity.
Qed.

Lemma subst1_var1_aux : forall n,
  subst 1 (Var 1) (church_aux n) = church_aux n.
Proof.
  induction n; simpl.
  - reflexivity.
  - rewrite IHn. reflexivity.
Qed.

Lemma subst_church_aux_gen : forall n s,
  subst 1 s (church_aux n) = iter n s (Var 0).
Proof.
  induction n; intros s; simpl.
  - reflexivity.
  - rewrite IHn. reflexivity.
Qed.

Lemma subst0_iter : forall n f x,
  subst 0 x (iter n (shift 1 0 f) (Var 0)) = iter n f x.
Proof.
  induction n; intros f x; simpl.
  - reflexivity.
  - rewrite (subst_shift f 0 x). rewrite IHn. reflexivity.
Qed.

Lemma subst_church_aux : forall n f x,
  subst 0 x (subst 1 (shift 1 0 f) (church_aux n)) = iter n f x.
Proof.
  intros n f x. rewrite subst_church_aux_gen. apply subst0_iter.
Qed.

Lemma subst0_shift11_aux : forall m t,
  subst 0 t (shift 1 1 (church_aux m)) = iter m (Var 1) t.
Proof.
  induction m; intros t; simpl.
  - reflexivity.
  - rewrite IHm. reflexivity.
Qed.

Lemma church_applied : forall n f,
  multi (App (church n) f)
        (Abs (subst 1 (shift 1 0 f) (church_aux n))).
Proof.
  intros n f. unfold church.
  apply multi_step. apply S_Beta.
Qed.

Lemma church_app_iter : forall n f x,
  multi (App (App (church n) f) x) (iter n f x).
Proof.
  intros n f x.
  eapply multi_trans.
  { apply multi_App1. apply church_applied. }
  eapply multi_trans.
  { apply multi_step. apply S_Beta. }
  rewrite subst_church_aux. apply multi_refl.
Qed.

Lemma subst_add_1 : forall n,
  subst 0 (church n)
    (Abs (Abs (Abs (App (App (Var 3) (Var 1))
                       (App (App (Var 2) (Var 1)) (Var 0))))))
  = Abs (Abs (Abs (App (App (church n) (Var 1))
                       (App (App (Var 2) (Var 1)) (Var 0))))).
Proof.
  intros n. cbn [subst].
  rewrite (shift_church n 1 0). rewrite (shift_church n 1 0).
  rewrite (shift_church n 1 0). reflexivity.
Qed.

Lemma subst_add_2 : forall n m,
  subst 0 (church m)
    (Abs (Abs (App (App (church n) (Var 1))
                   (App (App (Var 2) (Var 1)) (Var 0)))))
  = Abs (Abs (App (App (church n) (Var 1))
                  (App (App (church m) (Var 1)) (Var 0)))).
Proof.
  intros n m. cbn [subst].
  rewrite subst_church.
  rewrite (shift_church m 1 0). rewrite (shift_church m 1 0).
  reflexivity.
Qed.

Lemma add_correct : forall n m,
  multi (App (App church_add (church n)) (church m)) (church (n + m)).
Proof.
  intros n m. unfold church_add.
  eapply multi_trans.
  { apply multi_step. apply S_App1. apply S_Beta. }
  rewrite subst_add_1.
  eapply multi_trans.
  { apply multi_step. apply S_Beta. }
  rewrite subst_add_2.
  change (church (n + m)) with (Abs (Abs (church_aux (n + m)))).
  apply multi_Abs. apply multi_Abs.
  rewrite <- iter_church_aux. rewrite <- iter_app.
  eapply multi_trans.
  { apply church_app_iter. }
  apply multi_iter2. apply church_app_iter.
Qed.

Lemma subst_mul_1 : forall n,
  subst 0 (church n)
    (Abs (Abs (App (Var 2) (App (Var 1) (Var 0)))))
  = Abs (Abs (App (church n) (App (Var 1) (Var 0)))).
Proof.
  intros n. cbn [subst].
  rewrite (shift_church n 1 0). rewrite (shift_church n 1 0).
  reflexivity.
Qed.

Lemma subst_mul_2 : forall n m,
  subst 0 (church m)
    (Abs (App (church n) (App (Var 1) (Var 0))))
  = Abs (App (church n) (App (church m) (Var 0))).
Proof.
  intros n m. cbn [subst].
  rewrite subst_church.
  rewrite (shift_church m 1 0). reflexivity.
Qed.

Lemma mul_f : forall m,
  multi (App (church m) (Var 0)) (Abs (church_aux m)).
Proof.
  intros m.
  eapply multi_trans. { apply church_applied. }
  change (shift 1 0 (Var 0)) with (Var 1).
  rewrite subst1_var1_aux. apply multi_refl.
Qed.

Lemma iter_mul : forall n m,
  multi (iter n (Abs (shift 1 1 (church_aux m))) (Var 0))
        (church_aux (n * m)).
Proof.
  intros n m. induction n as [| k IHk]; simpl.
  - apply multi_refl.
  - eapply multi_trans.
    { apply multi_App2. apply IHk. }
    eapply multi_trans.
    { apply multi_step. apply S_Beta. }
    rewrite subst0_shift11_aux.
    rewrite <- (iter_church_aux (k * m)).
    rewrite iter_app.
    rewrite <- (iter_church_aux (m + k * m)).
    apply multi_refl.
Qed.

Lemma app_church_abs_aux : forall n m,
  multi (App (church n) (Abs (church_aux m)))
        (Abs (church_aux (n * m))).
Proof.
  intros n m.
  eapply multi_trans. { apply church_applied. }
  rewrite subst_church_aux_gen.
  change (shift 1 0 (Abs (church_aux m)))
    with (Abs (shift 1 1 (church_aux m))).
  apply multi_Abs. apply iter_mul.
Qed.

Lemma mul_correct : forall n m,
  multi (App (App church_mul (church n)) (church m)) (church (n * m)).
Proof.
  intros n m. unfold church_mul.
  eapply multi_trans.
  { apply multi_step. apply S_App1. apply S_Beta. }
  rewrite subst_mul_1.
  eapply multi_trans.
  { apply multi_step. apply S_Beta. }
  rewrite subst_mul_2.
  change (church (n * m)) with (Abs (Abs (church_aux (n * m)))).
  apply multi_Abs.
  eapply multi_trans.
  { apply multi_App2. apply mul_f. }
  apply app_church_abs_aux.
Qed.

Lemma subst_exp_1 : forall n,
  subst 0 (church n) (Abs (App (Var 0) (Var 1)))
  = Abs (App (Var 0) (church n)).
Proof.
  intros n. cbn [subst].
  rewrite (shift_church n 1 0). reflexivity.
Qed.

Lemma subst_exp_2 : forall n m,
  subst 0 (church m) (App (Var 0) (church n))
  = App (church m) (church n).
Proof.
  intros n m. cbn [subst].
  rewrite subst_church. reflexivity.
Qed.

Lemma exp_iter_succ : forall m n,
  multi (iter (S m) (church n) (Var 0))
        (Abs (church_aux (n ^ S m))).
Proof.
  induction m as [| k IHm]; intros n.
  - change (iter 1 (church n) (Var 0))
      with (App (church n) (Var 0)).
    rewrite Nat.pow_1_r.
    eapply multi_trans. { apply church_applied. }
    change (shift 1 0 (Var 0)) with (Var 1).
    rewrite subst1_var1_aux. apply multi_refl.
  - change (iter (S (S k)) (church n) (Var 0))
      with (App (church n) (iter (S k) (church n) (Var 0))).
    eapply multi_trans.
    { apply multi_App2. apply IHm. }
    change (n ^ S (S k)) with (n * n ^ S k).
    apply app_church_abs_aux.
Qed.

Lemma exp_correct_succ : forall n m,
  multi (App (App church_exp (church n)) (church (S m)))
        (church (n ^ S m)).
Proof.
  intros n m. unfold church_exp.
  eapply multi_trans.
  { apply multi_step. apply S_App1. apply S_Beta. }
  rewrite subst_exp_1.
  eapply multi_trans.
  { apply multi_step. apply S_Beta. }
  rewrite subst_exp_2.
  eapply multi_trans. { apply church_applied. }
  rewrite subst_church_aux_gen.
  rewrite (shift_church n 1 0).
  change (church (n ^ S m)) with (Abs (Abs (church_aux (n ^ S m)))).
  apply multi_Abs. apply exp_iter_succ.
Qed.

(* exp at m = 0 reduces to Abs (Var 0), NOT to church (n ^ 0) = *)
(* church 1: the stated exp_correct is false at m = 0. *)
Lemma exp_zero : forall n,
  multi (App (App church_exp (church n)) (church 0)) (Abs (Var 0)).
Proof.
  intros n. unfold church_exp.
  eapply multi_trans.
  { apply multi_step. apply S_App1. apply S_Beta. }
  rewrite subst_exp_1.
  eapply multi_trans.
  { apply multi_step. apply S_Beta. }
  rewrite subst_exp_2.
  apply multi_step. apply S_Beta.
Qed.

Lemma step_var0_absurd : forall t',
  step (Var 0) t' -> False.
Proof. intros t' H. inversion H. Qed.

Lemma step_abs_var0_absurd : forall t',
  step (Abs (Var 0)) t' -> False.
Proof.
  intros t' H. inversion H; subst.
  eapply step_var0_absurd. eassumption.
Qed.

Lemma multi_abs_var0_gen : forall a b,
  multi a b -> a = Abs (Var 0) -> b = Abs (Var 0).
Proof.
  intros a b H Ha. revert Ha.
  induction H as [| t t' Hs | t t' t'' H1 IH1 H2 IH2]; intros Ha.
  - exact Ha.
  - exfalso. rewrite Ha in Hs. eapply step_abs_var0_absurd. exact Hs.
  - apply IH2. apply IH1. exact Ha.
Qed.

Lemma multi_abs_var0 : forall t,
  multi (Abs (Var 0)) t -> t = Abs (Var 0).
Proof.
  intros t H. apply (multi_abs_var0_gen (Abs (Var 0)) t H).
  reflexivity.
Qed.

Lemma church1_neq_abs_var0 : church 1 <> Abs (Var 0).
Proof.
  unfold church. cbn [church_aux]. discriminate.
Qed.

Lemma decode_add : forall n m,
  exists t', multi (App (App church_add (church n)) (church m)) t'
             /\ decode t' = Some (n + m).
Proof.
  intros n m. exists (church (n + m)). split.
  - apply add_correct.
  - apply decode_church.
Qed.

Lemma decode_mul : forall n m,
  exists t', multi (App (App church_mul (church n)) (church m)) t'
             /\ decode t' = Some (n * m).
Proof.
  intros n m. exists (church (n * m)). split.
  - apply mul_correct.
  - apply decode_church.
Qed.

Lemma decode_exp_succ : forall n m,
  exists t', multi (App (App church_exp (church n)) (church (S m))) t'
             /\ decode t' = Some (n ^ S m).
Proof.
  intros n m. exists (church (n ^ S m)). split.
  - apply exp_correct_succ.
  - apply decode_church.
Qed.
