(* Phase 11.B — Coq: Scheme reference semantics (big-step). *)
(* SPDX-License-Identifier: AGPL-3.0-only *)
(*
   The Scheme reference evaluator as big-step inductive relations,
   mirroring scheme/evaluator.scm. Evaluation is left-to-right and
   call-by-value; comparisons return 1/0, exactly as the P-machine
   does; arrays are lists with bounds checks; the sum accumulates
   left-to-right with checked addition (so an intermediate overflow
   fails exactly where the P-machine's sum loop fails).
   Function calls (ECall) are evaluated by [Ev_Call] (PH11B-COQ-004,
   discharged): the callee is looked up in [fenv], the arguments
   are evaluated left-to-right to integers, the parameters are
   bound by [bind_params] (the body sees ONLY its parameters and
   its own lets), and the body must return an integer without
   printing. [eval_expr_no_call_undefined] states the precise
   boundary: a call to an undefined function has no derivation.
   The compiler correctness theorem (CompilerCorrectness.v) is
   proved for the arithmetic-expression subset, which is fully
   covered here; its determinism is proved there for that subset.
   Determinism of the FULL relation is proved by [eval_expr_det] /
   [eval_list_det] / [eval_stmts_det] (PH11B-COQ-005, discharged),
   by mutual induction over eval_expr/eval_list/eval_stmts (the
   three relations are one mutual inductive since PH11B-COQ-004),
   with inversion lemmas for each constructor.
*)

From Coq Require Import ZArith List Bool Lia.
Require Import Phase11B.MachineState Phase11B.Int64Semantics Phase11B.TypedIR.
Import ListNotations.
Open Scope Z_scope.

Inductive value : Type :=
  | VInt : Z -> value
  | VArr : list Z -> value.

Definition venv := nat -> option value.
Definition fenv := nat -> option (list nat * list stmt).

Definition empty_venv : venv := fun _ => None.
Definition empty_fenv : fenv := fun _ => None.

Definition update (env : venv) (x : nat) (v : value) : venv :=
  fun y => if Nat.eq_dec y x then Some v else env y.

(* Binary operations on integer values. Comparisons return 1/0. *)
Definition binop_eval (op : binop) (a b : Z) : option Z :=
  match op with
  | BAdd => checked_add a b
  | BSub => checked_sub a b
  | BMul => checked_mul a b
  | BDiv => checked_div a b
  | BMod => checked_mod a b
  | BEq => Some (if Z.eq_dec a b then 1 else 0)
  | BNe => Some (if Z.eq_dec a b then 0 else 1)
  | BLt => Some (if Z.ltb a b then 1 else 0)
  | BLe => Some (if Z.leb a b then 1 else 0)
  | BGt => Some (if Z.ltb b a then 1 else 0)
  | BGe => Some (if Z.leb b a then 1 else 0)
  end.

(* Checked sum, left-to-right (matching the P-machine sum loop). *)
Fixpoint sum_acc (acc : Z) (xs : list Z) : option Z :=
  match xs with
  | [] => Some acc
  | x :: rest =>
      match checked_add acc x with
      | None => None
      | Some acc' => sum_acc acc' rest
      end
  end.

Definition sum_list (xs : list Z) : option Z := sum_acc 0 xs.

(* --- parameter binding for function calls (PH11B-COQ-004) --- *)
(* [bind_params] binds the parameters left-to-right over [env];
   the body starts from [empty_venv], so a callee sees only its
   parameters and its own lets. *)

Fixpoint bind_params (params : list nat) (argvs : list value) (env : venv) : venv :=
  match params, argvs with
  | p :: ps, v :: vs => bind_params ps vs (update env p v)
  | _, _ => env
  end.

Lemma bind_params_not_in : forall params argvs env x,
  ~ In x params ->
  bind_params params argvs env x = env x.
Proof.
  induction params as [| p ps IH]; intros argvs env x Hnin.
  - reflexivity.
  - destruct argvs as [| v vs].
    + reflexivity.
    + simpl. rewrite IH.
      * unfold update. destruct (Nat.eq_dec x p) as [E | E].
        -- exfalso. apply Hnin. left. symmetry. exact E.
        -- reflexivity.
      * intros Hin. apply Hnin. right. exact Hin.
Qed.

Lemma bind_params_in : forall params argvs env p v,
  NoDup params ->
  length params = length argvs ->
  In (p, v) (combine params argvs) ->
  bind_params params argvs env p = Some v.
Proof.
  induction params as [| q qs IH]; intros argvs env p v Hnd Hlen Hin.
  - destruct argvs as [| w ws].
    + simpl in Hin. destruct Hin.
    + simpl in Hlen. discriminate.
  - destruct argvs as [| w ws].
    + simpl in Hlen. discriminate.
    + simpl in Hin. destruct Hin as [Heq | Hin].
      * injection Heq as Hq Hv. subst q. subst w.
        cbn [bind_params]. rewrite bind_params_not_in
          by (inversion Hnd; subst; exact H1).
        unfold update. destruct (Nat.eq_dec p p) as [E | E].
        -- reflexivity.
        -- exfalso. apply E. reflexivity.
      * assert (Hlen' : length qs = length ws) by (simpl in Hlen; lia).
        assert (Hnd' : NoDup qs) by (inversion Hnd; subst; exact H2).
        cbn [bind_params].
        rewrite (IH ws (update env q w) p v Hnd' Hlen' Hin).
        reflexivity.
Qed.

Inductive eval_expr : venv -> fenv -> expr -> value -> Prop :=
  | Ev_Int : forall env fenv n,
      in_int64 n ->
      eval_expr env fenv (EInt n) (VInt n)
  | Ev_Var : forall env fenv x v,
      env x = Some v ->
      eval_expr env fenv (EVar x) v
  | Ev_Neg : forall env fenv e a v,
      eval_expr env fenv e (VInt a) ->
      checked_neg a = Some v ->
      eval_expr env fenv (ENeg e) (VInt v)
  | Ev_Bin : forall env fenv op a b va vb v,
      eval_expr env fenv a (VInt va) ->
      eval_expr env fenv b (VInt vb) ->
      binop_eval op va vb = Some v ->
      eval_expr env fenv (EBin op a b) (VInt v)
  | Ev_Arr : forall env fenv es vs,
      eval_list env fenv es vs ->
      eval_expr env fenv (EArr es) (VArr vs)
  | Ev_Index : forall env fenv a i arr idx v,
      eval_expr env fenv a (VArr arr) ->
      eval_expr env fenv i (VInt idx) ->
      (0 <= idx < Z.of_nat (length arr))%Z ->
      nth_error arr (Z.to_nat idx) = Some v ->
      eval_expr env fenv (EIndex a i) (VInt v)
  | Ev_Len : forall env fenv e arr,
      eval_expr env fenv e (VArr arr) ->
      eval_expr env fenv (ELen e) (VInt (Z.of_nat (length arr)))
  | Ev_Sum : forall env fenv e arr s,
      eval_expr env fenv e (VArr arr) ->
      sum_list arr = Some s ->
      eval_expr env fenv (ESum e) (VInt s)
  | Ev_Call : forall env fenv f args argvs params body r env',
      fenv f = Some (params, body) ->
      eval_list env fenv args argvs ->
      length params = length argvs ->
      eval_stmts (bind_params params (map VInt argvs) empty_venv)
                 fenv body [] (Some (VInt r), env', []) ->
      eval_expr env fenv (ECall f args) (VInt r)
with eval_list : venv -> fenv -> list expr -> list Z -> Prop :=
  | Ev_Nil : forall env fenv,
      eval_list env fenv [] []
  | Ev_Cons : forall env fenv e es v vs,
      eval_expr env fenv e (VInt v) ->
      eval_list env fenv es vs ->
      eval_list env fenv (e :: es) (v :: vs)
(* Statement blocks. The result triple is (return value, final
   environment, final output): None means the block completed
   normally; Some v means it returned v. A Return exits the block
   immediately (the rest is not evaluated). *)
with eval_stmts : venv -> fenv -> list stmt -> list Z ->
  (option value * venv * list Z) -> Prop :=
  | EvS_Empty : forall env fenv out,
      eval_stmts env fenv [] out (None, env, out)
  | EvS_Let : forall env fenv x e v rest out r env' out',
      eval_expr env fenv e v ->
      eval_stmts (update env x v) fenv rest out (r, env', out') ->
      eval_stmts env fenv (SLet x e :: rest) out (r, env', out')
  | EvS_Assign : forall env fenv x e v rest out r env' out',
      env x <> None ->
      eval_expr env fenv e v ->
      eval_stmts (update env x v) fenv rest out (r, env', out') ->
      eval_stmts env fenv (SAssign x e :: rest) out (r, env', out')
  | EvS_Print : forall env fenv e v rest out r env' out',
      eval_expr env fenv e (VInt v) ->
      eval_stmts env fenv rest (out ++ [v]) (r, env', out') ->
      eval_stmts env fenv (SPrint e :: rest) out (r, env', out')
  | EvS_Return : forall env fenv e v rest out,
      eval_expr env fenv e v ->
      eval_stmts env fenv (SReturn e :: rest) out (Some v, env, out).

(* A call to a function [fenv] does not define has no derivation.
   This is the precise boundary of [Ev_Call]: the rule applies
   exactly when [fenv f] is defined. *)
Lemma eval_expr_no_call_undefined : forall env fenv f args v,
  fenv f = None -> ~ eval_expr env fenv (ECall f args) v.
Proof.
  intros env fenv f args v Hf H. inversion H; congruence.
Qed.

(* A concrete call derivation: [f 42] where [f x = return x]. *)
Definition fenv_ex : fenv :=
  fun n => if Nat.eq_dec n 1 then Some ([10%nat], [SReturn (EVar 10)]) else None.

Example eval_call_example :
  eval_expr empty_venv fenv_ex (ECall 1 [EInt 42]) (VInt 42).
Proof.
  apply (Ev_Call empty_venv fenv_ex 1 [EInt 42] [42] [10%nat]
                 [SReturn (EVar 10)] 42
                 (bind_params [10%nat] [VInt 42] empty_venv)).
  - reflexivity.
  - apply Ev_Cons.
    + apply Ev_Int. unfold in_int64, int64_min, int64_max. lia.
    + apply Ev_Nil.
  - reflexivity.
  - apply EvS_Return. apply Ev_Var. reflexivity.
Qed.

Scheme eval_expr_mutind := Induction for eval_expr Sort Prop
  with eval_list_mutind := Induction for eval_list Sort Prop
  with eval_stmts_mutind := Induction for eval_stmts Sort Prop.

(* --- inversion lemmas (PH11B-COQ-005) --- *)

Lemma eval_expr_int_inv : forall env fenv n v,
  eval_expr env fenv (EInt n) v -> v = VInt n /\ in_int64 n.
Proof. intros env fenv n v H. inversion H. subst. split; [reflexivity | assumption]. Qed.

Lemma eval_expr_var_inv : forall env fenv x v,
  eval_expr env fenv (EVar x) v -> env x = Some v.
Proof. intros env fenv x v H. inversion H. subst. assumption. Qed.

Lemma eval_expr_neg_inv : forall env fenv e v,
  eval_expr env fenv (ENeg e) v ->
  exists a v', v = VInt v' /\ eval_expr env fenv e (VInt a) /\ checked_neg a = Some v'.
Proof.
  intros env fenv e v H. inversion H. subst.
  eexists. eexists. repeat split; eauto.
Qed.

Lemma eval_expr_bin_inv : forall env fenv op a b v,
  eval_expr env fenv (EBin op a b) v ->
  exists va vb v', v = VInt v' /\ eval_expr env fenv a (VInt va) /\
    eval_expr env fenv b (VInt vb) /\ binop_eval op va vb = Some v'.
Proof.
  intros env fenv op a b v H. inversion H. subst.
  eexists. eexists. eexists. repeat split; eauto.
Qed.

Lemma eval_expr_arr_inv : forall env fenv es v,
  eval_expr env fenv (EArr es) v ->
  exists vs, v = VArr vs /\ eval_list env fenv es vs.
Proof.
  intros env fenv es v H. inversion H. subst.
  eexists. split; eauto.
Qed.

Lemma eval_expr_index_inv : forall env fenv a i v,
  eval_expr env fenv (EIndex a i) v ->
  exists arr idx v', v = VInt v' /\ eval_expr env fenv a (VArr arr) /\
    eval_expr env fenv i (VInt idx) /\
    (0 <= idx < Z.of_nat (length arr))%Z /\
    nth_error arr (Z.to_nat idx) = Some v'.
Proof.
  intros env fenv a i v H. inversion H. subst.
  match goal with
  | [ Hb : (0 <= _ < _)%Z |- _ ] => destruct Hb as [Hb1 Hb2]
  end.
  eexists. eexists. eexists. repeat split; eauto.
Qed.

Lemma eval_expr_len_inv : forall env fenv e v,
  eval_expr env fenv (ELen e) v ->
  exists arr, v = VInt (Z.of_nat (length arr)) /\ eval_expr env fenv e (VArr arr).
Proof.
  intros env fenv e v H. inversion H. subst.
  eexists. split; eauto.
Qed.

Lemma eval_expr_sum_inv : forall env fenv e v,
  eval_expr env fenv (ESum e) v ->
  exists arr s, v = VInt s /\ eval_expr env fenv e (VArr arr) /\ sum_list arr = Some s.
Proof.
  intros env fenv e v H. inversion H. subst.
  eexists. eexists. repeat split; eauto.
Qed.

Lemma eval_expr_call_inv : forall env fenv f args v,
  eval_expr env fenv (ECall f args) v ->
  exists argvs params body r env',
    v = VInt r /\ fenv f = Some (params, body) /\ eval_list env fenv args argvs /\
    length params = length argvs /\
    eval_stmts (bind_params params (map VInt argvs) empty_venv) fenv body [] (Some (VInt r), env', []).
Proof.
  intros env fenv f args v H. inversion H. subst.
  eexists. eexists. eexists. eexists. eexists. repeat split; eauto.
Qed.

Lemma eval_list_nil_inv : forall env fenv vs,
  eval_list env fenv [] vs -> vs = [].
Proof. intros env fenv vs H. inversion H. reflexivity. Qed.

Lemma eval_list_cons_inv : forall env fenv e es vs,
  eval_list env fenv (e :: es) vs ->
  exists v vs', vs = v :: vs' /\ eval_expr env fenv e (VInt v) /\ eval_list env fenv es vs'.
Proof.
  intros env fenv e es vs H. inversion H. subst.
  eexists. eexists. repeat split; eauto.
Qed.

Lemma eval_stmts_empty_inv : forall env fenv out r,
  eval_stmts env fenv [] out r -> r = (None, env, out).
Proof. intros env fenv out r H. inversion H. reflexivity. Qed.

Lemma eval_stmts_let_inv : forall env fenv x e rest out r,
  eval_stmts env fenv (SLet x e :: rest) out r ->
  exists v, eval_expr env fenv e v /\ eval_stmts (update env x v) fenv rest out r.
Proof.
  intros env fenv x e rest out r H. inversion H. subst.
  eexists. split; eauto.
Qed.

Lemma eval_stmts_assign_inv : forall env fenv x e rest out r,
  eval_stmts env fenv (SAssign x e :: rest) out r ->
  exists v, env x <> None /\ eval_expr env fenv e v /\ eval_stmts (update env x v) fenv rest out r.
Proof.
  intros env fenv x e rest out r H. inversion H. subst.
  eexists. repeat split; eauto.
Qed.

Lemma eval_stmts_print_inv : forall env fenv e rest out r,
  eval_stmts env fenv (SPrint e :: rest) out r ->
  exists v, eval_expr env fenv e (VInt v) /\ eval_stmts env fenv rest (out ++ [v]) r.
Proof.
  intros env fenv e rest out r H. inversion H. subst.
  eexists. split; eauto.
Qed.

Lemma eval_stmts_return_inv : forall env fenv e rest out r,
  eval_stmts env fenv (SReturn e :: rest) out r ->
  exists v, r = (Some v, env, out) /\ eval_expr env fenv e v.
Proof.
  intros env fenv e rest out r H. inversion H. subst.
  eexists. split; eauto.
Qed.

(* --- determinism, by mutual induction (PH11B-COQ-005) --- *)

Lemma eval_expr_det : forall env fenv e v1 v2,
  eval_expr env fenv e v1 -> eval_expr env fenv e v2 -> v1 = v2
with eval_list_det : forall env fenv es vs1 vs2,
  eval_list env fenv es vs1 -> eval_list env fenv es vs2 -> vs1 = vs2
with eval_stmts_det : forall env fenv ss out r1 r2,
  eval_stmts env fenv ss out r1 -> eval_stmts env fenv ss out r2 -> r1 = r2.
Proof.
  - intros env fenv e v1 v2 H1. revert v2.
    induction H1 as
      [ env fenv n Hin
      | env fenv x v Hx
      | env fenv e a v He IH Heq
      | env fenv op a b va vb v Hea IHa Heb IHb Hop
      | env fenv es vs Hl
      | env fenv a i arr idx v Hea IHa Hei IHi Hb Hnth
      | env fenv e arr He IHe
      | env fenv e arr s He IHe Hsum
      | env fenv f args argvs params body r env' Hf Hl Hlen Hb ];
      intros v2 H2.
    + (* Ev_Int *)
      apply eval_expr_int_inv in H2. destruct H2 as [Hv _]. congruence.
    + (* Ev_Var *)
      apply eval_expr_var_inv in H2. congruence.
    + (* Ev_Neg *)
      destruct (eval_expr_neg_inv _ _ _ _ H2) as [a' [v' [Hv [He' Heq']]]].
      subst v2.
      assert (Ha : VInt a = VInt a') by (apply IH; exact He').
      injection Ha as Ha. subst a'. congruence.
    + (* Ev_Bin *)
      destruct (eval_expr_bin_inv _ _ _ _ _ _ H2) as [va' [vb' [v' [Hv [Hea' [Heb' Hop']]]]]].
      subst v2.
      assert (Ha : VInt va = VInt va') by (apply IHa; exact Hea').
      assert (Hb : VInt vb = VInt vb') by (apply IHb; exact Heb').
      injection Ha as Ha. injection Hb as Hb. subst va'. subst vb'. congruence.
    + (* Ev_Arr *)
      destruct (eval_expr_arr_inv _ _ _ _ H2) as [vs' [Hv Hl']].
      subst v2.
      assert (Hvs : vs = vs') by (exact (eval_list_det env fenv es vs vs' Hl Hl')).
      congruence.
    + (* Ev_Index *)
      destruct (eval_expr_index_inv _ _ _ _ _ H2) as [arr' [idx' [v' [Hv [Hea' [Hei' [_ Hnth']]]]]]].
      subst v2.
      assert (Ha : VArr arr = VArr arr') by (apply IHa; exact Hea').
      assert (Hi : VInt idx = VInt idx') by (apply IHi; exact Hei').
      injection Ha as Ha. injection Hi as Hi. subst arr'. subst idx'. congruence.
    + (* Ev_Len *)
      destruct (eval_expr_len_inv _ _ _ _ H2) as [arr' [Hv He']].
      subst v2.
      assert (Ha : VArr arr = VArr arr') by (apply IHe; exact He').
      injection Ha as Ha. subst arr'. reflexivity.
    + (* Ev_Sum *)
      destruct (eval_expr_sum_inv _ _ _ _ H2) as [arr' [s' [Hv [He' Hsum']]]].
      subst v2.
      assert (Ha : VArr arr = VArr arr') by (apply IHe; exact He').
      injection Ha as Ha. subst arr'. congruence.
    + (* Ev_Call *)
      destruct (eval_expr_call_inv _ _ _ _ _ H2) as [argvs' [params' [body' [r' [env'' [Hv [Hf' [Hl' [Hlen' Hb']]]]]]]]].
      subst v2.
      rewrite Hf in Hf'. injection Hf' as Hparams Hbody. subst params'. subst body'.
      assert (Hargs : argvs = argvs') by (exact (eval_list_det env fenv args argvs argvs' Hl Hl')).
      subst argvs'.
      assert (Hbodies : (Some (VInt r), env', []) = (Some (VInt r'), env'', []))
        by (exact (eval_stmts_det (bind_params params (map VInt argvs) empty_venv) fenv body [] (Some (VInt r), env', []) (Some (VInt r'), env'', []) Hb Hb')).
      congruence.
  - intros env fenv es vs1 vs2 H1. revert vs2.
    induction H1 as
      [ env fenv
      | env fenv e es v vs He Hl IH ];
      intros vs2 H2.
    + (* Ev_Nil *)
      apply eval_list_nil_inv in H2. congruence.
    + (* Ev_Cons *)
      destruct (eval_list_cons_inv _ _ _ _ _ H2) as [v' [vs' [Hv [He' Hl']]]].
      subst vs2.
      assert (Hv1 : VInt v = VInt v') by (exact (eval_expr_det env fenv e (VInt v) (VInt v') He He')).
      assert (Hvs : vs = vs') by (apply IH; exact Hl').
      injection Hv1 as Hv1. subst v'. congruence.
  - intros env fenv ss out r1 r2 H1. revert r2.
    induction H1 as
      [ env fenv out
      | env fenv x e v rest out r env' out' He Htail IH
      | env fenv x e v rest out r env' out' Hne He Htail IH
      | env fenv e v rest out r env' out' He Htail IH
      | env fenv e v rest out He ];
      intros r2 H2.
    + (* EvS_Empty *)
      apply eval_stmts_empty_inv in H2. congruence.
    + (* EvS_Let *)
      destruct (eval_stmts_let_inv _ _ _ _ _ _ _ H2) as [v' [He' Htail']].
      assert (Hv : v = v') by (exact (eval_expr_det env fenv e v v' He He')).
      subst v'. apply IH. exact Htail'.
    + (* EvS_Assign *)
      destruct (eval_stmts_assign_inv _ _ _ _ _ _ _ H2) as [v' [_ [He' Htail']]].
      assert (Hv : v = v') by (exact (eval_expr_det env fenv e v v' He He')).
      subst v'. apply IH. exact Htail'.
    + (* EvS_Print *)
      destruct (eval_stmts_print_inv _ _ _ _ _ _ H2) as [v' [He' Htail']].
      assert (Hv : VInt v = VInt v') by (exact (eval_expr_det env fenv e (VInt v) (VInt v') He He')).
      injection Hv as Hv. subst v'. apply IH. exact Htail'.
    + (* EvS_Return *)
      destruct (eval_stmts_return_inv _ _ _ _ _ _ H2) as [v' [Hr He']].
      subst r2.
      assert (Hv : v = v') by (exact (eval_expr_det env fenv e v v' He He')).
      congruence.
Qed.
