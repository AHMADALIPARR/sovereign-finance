(* Phase 11.B — Coq: compiler correctness for the arithmetic subset. *)
(* SPDX-License-Identifier: AGPL-3.0-only *)
(*
   The ML compiler lowers admitted source programs to the actual
   P-machine instruction set. This file proves that the lowering
   is correct for the arithmetic-expression subset, defined by
   [aexpr]: integer literals, unary minus, and the eleven binary
   operators. The proof is by induction on the big-step
   evaluation derivation of [eval_aexpr], using the fuel-splitting
   lemma [run_add] and the exact step semantics of
   OperationalSemantics.v. The subset is explicit: arrays,
   variables, and statements are NOT covered here (the statement
   semantics is PH11B-COQ-006). Function calls are covered by
   [call_correct] (PH11B-COQ-004, discharged): argument lists
   compile by [compile_list_correct], [step_call]/[step_ret]
   compute the CALL/RET steps, and the callee region's behaviour
   is an explicit hypothesis of the theorem -- it is exactly what
   PH11B-COQ-006 discharges for a compiled statement body, and
   it is stated openly here, not hidden. Stack space is bounded
   by [asize]: the initial stack plus the size of the expression
   must fit in [stack_max].
*)

From Coq Require Import ZArith List Bool Lia.
Require Import Phase11B.MachineState Phase11B.Int64Semantics Phase11B.TypedIR Phase11B.SchemeSemantics Phase11B.OperationalSemantics.
Import ListNotations.
Open Scope Z_scope.

(* --- the arithmetic-expression subset --- *)

Inductive aexpr : Type :=
  | AInt : Z -> aexpr
  | ANeg : aexpr -> aexpr
  | ABin : binop -> aexpr -> aexpr -> aexpr.

Fixpoint aexpr_to_expr (a : aexpr) : expr :=
  match a with
  | AInt n => EInt n
  | ANeg a' => ENeg (aexpr_to_expr a')
  | ABin op a' b' => EBin op (aexpr_to_expr a') (aexpr_to_expr b')
  end.

Fixpoint asize (a : aexpr) : nat :=
  match a with
  | AInt _ => 1
  | ANeg a' => (1 + asize a')%nat
  | ABin _ a' b' => (1 + asize a' + asize b')%nat
  end.

Lemma asize_pos : forall a, (1 <= asize a)%nat.
Proof. induction a; simpl; lia. Qed.

Definition binop_instr (op : binop) : instr :=
  match op with
  | BAdd => ADD
  | BSub => SUB
  | BMul => MUL
  | BDiv => DIV
  | BMod => MOD
  | BEq => EQ
  | BNe => NE
  | BLt => LT
  | BLe => LE
  | BGt => GT
  | BGe => GE
  end.

Fixpoint compile (a : aexpr) : list instr :=
  match a with
  | AInt n => [LIT n]
  | ANeg a' => compile a' ++ [NEG]
  | ABin op a' b' => compile a' ++ compile b' ++ [binop_instr op]
  end.

Lemma compile_length_neg : forall a,
  length (compile (ANeg a)) = (length (compile a) + 1)%nat.
Proof.
  intros a. simpl. rewrite app_length. simpl. lia.
Qed.

Lemma compile_length_bin : forall op a b,
  length (compile (ABin op a b))
  = (length (compile a) + length (compile b) + 1)%nat.
Proof.
  intros op a b. simpl. rewrite !app_length. simpl. lia.
Qed.

(* --- big-step evaluation of arithmetic expressions --- *)

Inductive eval_aexpr : aexpr -> Z -> Prop :=
  | EA_Int : forall n,
      in_int64 n ->
      eval_aexpr (AInt n) n
  | EA_Neg : forall a x v,
      eval_aexpr a x ->
      checked_neg x = Some v ->
      eval_aexpr (ANeg a) v
  | EA_Bin : forall op a b x y v,
      eval_aexpr a x ->
      eval_aexpr b y ->
      binop_eval op x y = Some v ->
      eval_aexpr (ABin op a b) v.

(* --- inversion lemmas --- *)

Lemma eval_aexpr_int_inv : forall n v,
  eval_aexpr (AInt n) v -> v = n /\ in_int64 n.
Proof.
  intros n v H. inversion H. subst. split; [reflexivity | assumption].
Qed.

Lemma eval_aexpr_neg_inv : forall a v,
  eval_aexpr (ANeg a) v ->
  exists x v', v = v' /\ eval_aexpr a x /\ checked_neg x = Some v'.
Proof.
  intros a v H. inversion H. subst.
  eexists. eexists. repeat split; eauto.
Qed.

Lemma eval_aexpr_bin_inv : forall op a b v,
  eval_aexpr (ABin op a b) v ->
  exists x y v', v = v' /\ eval_aexpr a x /\ eval_aexpr b y
                 /\ binop_eval op x y = Some v'.
Proof.
  intros op a b v H. inversion H. subst.
  eexists. eexists. eexists. repeat split; eauto.
Qed.

(* --- determinism of the arithmetic evaluation --- *)

Lemma eval_aexpr_det : forall a v1 v2,
  eval_aexpr a v1 -> eval_aexpr a v2 -> v1 = v2.
Proof.
  intros a v1 v2 H1. revert v2.
  induction H1 as [n Hin | a x v He IH Heq | op a b x y v He1 IH1 He2 IH2 Heq];
    intros v2 H2.
  - apply eval_aexpr_int_inv in H2. destruct H2 as [H2 _]. congruence.
  - apply eval_aexpr_neg_inv in H2.
    destruct H2 as [x' [v' [Hv' [He' Heq']]]].
    assert (Hxx : x = x') by (apply IH; exact He').
    subst x'. congruence.
  - apply eval_aexpr_bin_inv in H2.
    destruct H2 as [x' [y' [v' [Hv' [He1' [He2' Heq']]]]]].
    assert (Hxx : x = x') by (apply IH1; exact He1').
    assert (Hyy : y = y') by (apply IH2; exact He2').
    subst x'. subst y'. congruence.
Qed.

(* --- the arithmetic subset agrees with the full semantics --- *)

Lemma eval_aexpr_sound : forall a v env fenv,
  eval_aexpr a v -> eval_expr env fenv (aexpr_to_expr a) (VInt v).
Proof.
  intros a v env fenv H.
  induction H as [n Hin | a x v He IH Heq | op a b x y v He1 IH1 He2 IH2 Heq].
  - simpl. apply Ev_Int. exact Hin.
  - simpl. apply Ev_Neg with (a := x). exact IH. exact Heq.
  - simpl. apply Ev_Bin with (va := x) (vb := y). exact IH1. exact IH2. exact Heq.
Qed.

(* --- locating instructions in concatenated programs --- *)

Lemma nth_error_pre_single : forall (A : Type) (pre : list A) (x : A) (rest : list A),
  nth_error (pre ++ x :: rest) (length pre) = Some x.
Proof.
  intros A pre x rest.
  rewrite nth_error_app2 by lia.
  rewrite Nat.sub_diag. reflexivity.
Qed.

Lemma nth_error_pre_two : forall (A : Type) (pre l : list A) (x : A) (rest : list A),
  nth_error (pre ++ l ++ x :: rest) ((length pre + length l)%nat) = Some x.
Proof.
  intros A pre l x rest.
  rewrite nth_error_app2 by lia.
  replace ((length pre + length l - length pre)%nat) with (length l) by lia.
  rewrite nth_error_app2 by lia.
  rewrite Nat.sub_diag. reflexivity.
Qed.

Lemma nth_error_pre_three : forall (A : Type) (pre l1 l2 : list A) (x : A) (rest : list A),
  nth_error (pre ++ l1 ++ l2 ++ x :: rest)
            ((length pre + length l1 + length l2)%nat) = Some x.
Proof.
  intros A pre l1 l2 x rest.
  rewrite nth_error_app2 by lia.
  replace ((length pre + length l1 + length l2 - length pre)%nat)
    with ((length l1 + length l2)%nat) by lia.
  rewrite nth_error_app2 by lia.
  replace ((length l1 + length l2 - length l1)%nat) with (length l2) by lia.
  rewrite nth_error_app2 by lia.
  rewrite Nat.sub_diag. reflexivity.
Qed.

(* --- single-step computations --- *)
(* Each lemma computes [step] for one instruction form, given the
   state it is fetched from. The result is stated as an explicit
   record so the compiler proof can rewrite with it directly. *)

Lemma step_lit : forall prog st n,
  st_fail st = None ->
  nth_error prog (st_pc st) = Some (LIT n) ->
  (length (st_stack st) < stack_max)%nat ->
  step prog st =
  mkState ((st_pc st + 1)%nat) (n :: st_stack st) (st_calls st)
          (st_mem st) (st_out st) ((st_steps st + 1)%nat) None.
Proof.
  intros prog st n Hfail Hnth Hlen.
  assert (Hb : (length (st_stack st) <? stack_max)%nat = true)
    by (apply Nat.ltb_lt; exact Hlen).
  unfold step. rewrite Hfail, Hnth.
  unfold tick, advance.
  unfold exec, push1.
  simpl.
  rewrite Hb.
  unfold set_stack. rewrite Hfail. reflexivity.
Qed.

Lemma step_neg : forall prog st x rest v,
  st_fail st = None ->
  nth_error prog (st_pc st) = Some NEG ->
  st_stack st = x :: rest ->
  checked_neg x = Some v ->
  (length rest < stack_max)%nat ->
  step prog st =
  mkState ((st_pc st + 1)%nat) (v :: rest) (st_calls st)
          (st_mem st) (st_out st) ((st_steps st + 1)%nat) None.
Proof.
  intros prog st x rest v Hfail Hnth Hstk Hop Hlen.
  assert (Hb : (length rest <? stack_max)%nat = true)
    by (apply Nat.ltb_lt; exact Hlen).
  unfold step. rewrite Hfail, Hnth.
  unfold tick, advance. rewrite Hstk.
  unfold exec, unop, pop1, push1.
  simpl.
  rewrite Hop, Hb.
  unfold set_stack. rewrite Hfail. reflexivity.
Qed.

Lemma step_add : forall prog st a b rest v,
  st_fail st = None ->
  nth_error prog (st_pc st) = Some ADD ->
  st_stack st = b :: a :: rest ->
  checked_add a b = Some v ->
  (length rest < stack_max)%nat ->
  step prog st =
  mkState ((st_pc st + 1)%nat) (v :: rest) (st_calls st)
          (st_mem st) (st_out st) ((st_steps st + 1)%nat) None.
Proof.
  intros prog st a b rest v Hfail Hnth Hstk Hop Hlen.
  assert (Hb : (length rest <? stack_max)%nat = true)
    by (apply Nat.ltb_lt; exact Hlen).
  unfold step. rewrite Hfail, Hnth.
  unfold tick, advance. rewrite Hstk.
  unfold exec, binop_exec, pop1, push1.
  simpl.
  rewrite Hop, Hb.
  unfold set_stack. rewrite Hfail. reflexivity.
Qed.

Lemma step_sub : forall prog st a b rest v,
  st_fail st = None ->
  nth_error prog (st_pc st) = Some SUB ->
  st_stack st = b :: a :: rest ->
  checked_sub a b = Some v ->
  (length rest < stack_max)%nat ->
  step prog st =
  mkState ((st_pc st + 1)%nat) (v :: rest) (st_calls st)
          (st_mem st) (st_out st) ((st_steps st + 1)%nat) None.
Proof.
  intros prog st a b rest v Hfail Hnth Hstk Hop Hlen.
  assert (Hb : (length rest <? stack_max)%nat = true)
    by (apply Nat.ltb_lt; exact Hlen).
  unfold step. rewrite Hfail, Hnth.
  unfold tick, advance. rewrite Hstk.
  unfold exec, binop_exec, pop1, push1.
  simpl.
  rewrite Hop, Hb.
  unfold set_stack. rewrite Hfail. reflexivity.
Qed.

Lemma step_mul : forall prog st a b rest v,
  st_fail st = None ->
  nth_error prog (st_pc st) = Some MUL ->
  st_stack st = b :: a :: rest ->
  checked_mul a b = Some v ->
  (length rest < stack_max)%nat ->
  step prog st =
  mkState ((st_pc st + 1)%nat) (v :: rest) (st_calls st)
          (st_mem st) (st_out st) ((st_steps st + 1)%nat) None.
Proof.
  intros prog st a b rest v Hfail Hnth Hstk Hop Hlen.
  assert (Hb : (length rest <? stack_max)%nat = true)
    by (apply Nat.ltb_lt; exact Hlen).
  unfold step. rewrite Hfail, Hnth.
  unfold tick, advance. rewrite Hstk.
  unfold exec, binop_exec, pop1, push1.
  simpl.
  rewrite Hop, Hb.
  unfold set_stack. rewrite Hfail. reflexivity.
Qed.

Lemma step_div : forall prog st a b rest v,
  st_fail st = None ->
  nth_error prog (st_pc st) = Some DIV ->
  st_stack st = b :: a :: rest ->
  checked_div a b = Some v ->
  (length rest < stack_max)%nat ->
  step prog st =
  mkState ((st_pc st + 1)%nat) (v :: rest) (st_calls st)
          (st_mem st) (st_out st) ((st_steps st + 1)%nat) None.
Proof.
  intros prog st a b rest v Hfail Hnth Hstk Hop Hlen.
  assert (Hb : (length rest <? stack_max)%nat = true)
    by (apply Nat.ltb_lt; exact Hlen).
  unfold step. rewrite Hfail, Hnth.
  unfold tick, advance. rewrite Hstk.
  unfold exec, divop, pop1, push1.
  simpl.
  rewrite Hop, Hb.
  unfold set_stack. rewrite Hfail. reflexivity.
Qed.

Lemma step_mod : forall prog st a b rest v,
  st_fail st = None ->
  nth_error prog (st_pc st) = Some MOD ->
  st_stack st = b :: a :: rest ->
  checked_mod a b = Some v ->
  (length rest < stack_max)%nat ->
  step prog st =
  mkState ((st_pc st + 1)%nat) (v :: rest) (st_calls st)
          (st_mem st) (st_out st) ((st_steps st + 1)%nat) None.
Proof.
  intros prog st a b rest v Hfail Hnth Hstk Hop Hlen.
  assert (Hb : (length rest <? stack_max)%nat = true)
    by (apply Nat.ltb_lt; exact Hlen).
  unfold step. rewrite Hfail, Hnth.
  unfold tick, advance. rewrite Hstk.
  unfold exec, divop, pop1, push1.
  simpl.
  rewrite Hop, Hb.
  unfold set_stack. rewrite Hfail. reflexivity.
Qed.

(* Comparisons: the pushed value is the boolean comparison. *)

Lemma step_eq : forall prog st a b rest,
  st_fail st = None ->
  nth_error prog (st_pc st) = Some EQ ->
  st_stack st = b :: a :: rest ->
  (length rest < stack_max)%nat ->
  step prog st =
  mkState ((st_pc st + 1)%nat) ((if Z.eqb a b then 1 else 0) :: rest) (st_calls st)
          (st_mem st) (st_out st) ((st_steps st + 1)%nat) None.
Proof.
  intros prog st a b rest Hfail Hnth Hstk Hlen.
  assert (Hb : (length rest <? stack_max)%nat = true)
    by (apply Nat.ltb_lt; exact Hlen).
  unfold step. rewrite Hfail, Hnth.
  unfold tick, advance. rewrite Hstk.
  unfold exec, cmpop, pop1, push1.
  simpl.
  rewrite Hb.
  unfold set_stack. rewrite Hfail. reflexivity.
Qed.

Lemma step_ne : forall prog st a b rest,
  st_fail st = None ->
  nth_error prog (st_pc st) = Some NE ->
  st_stack st = b :: a :: rest ->
  (length rest < stack_max)%nat ->
  step prog st =
  mkState ((st_pc st + 1)%nat) ((if negb (Z.eqb a b) then 1 else 0) :: rest) (st_calls st)
          (st_mem st) (st_out st) ((st_steps st + 1)%nat) None.
Proof.
  intros prog st a b rest Hfail Hnth Hstk Hlen.
  assert (Hb : (length rest <? stack_max)%nat = true)
    by (apply Nat.ltb_lt; exact Hlen).
  unfold step. rewrite Hfail, Hnth.
  unfold tick, advance. rewrite Hstk.
  unfold exec, cmpop, pop1, push1.
  simpl.
  rewrite Hb.
  unfold set_stack. rewrite Hfail. reflexivity.
Qed.

Lemma step_lt : forall prog st a b rest,
  st_fail st = None ->
  nth_error prog (st_pc st) = Some LT ->
  st_stack st = b :: a :: rest ->
  (length rest < stack_max)%nat ->
  step prog st =
  mkState ((st_pc st + 1)%nat) ((if Z.ltb a b then 1 else 0) :: rest) (st_calls st)
          (st_mem st) (st_out st) ((st_steps st + 1)%nat) None.
Proof.
  intros prog st a b rest Hfail Hnth Hstk Hlen.
  assert (Hb : (length rest <? stack_max)%nat = true)
    by (apply Nat.ltb_lt; exact Hlen).
  unfold step. rewrite Hfail, Hnth.
  unfold tick, advance. rewrite Hstk.
  unfold exec, cmpop, pop1, push1.
  simpl.
  rewrite Hb.
  unfold set_stack. rewrite Hfail. reflexivity.
Qed.

Lemma step_le : forall prog st a b rest,
  st_fail st = None ->
  nth_error prog (st_pc st) = Some LE ->
  st_stack st = b :: a :: rest ->
  (length rest < stack_max)%nat ->
  step prog st =
  mkState ((st_pc st + 1)%nat) ((if Z.leb a b then 1 else 0) :: rest) (st_calls st)
          (st_mem st) (st_out st) ((st_steps st + 1)%nat) None.
Proof.
  intros prog st a b rest Hfail Hnth Hstk Hlen.
  assert (Hb : (length rest <? stack_max)%nat = true)
    by (apply Nat.ltb_lt; exact Hlen).
  unfold step. rewrite Hfail, Hnth.
  unfold tick, advance. rewrite Hstk.
  unfold exec, cmpop, pop1, push1.
  simpl.
  rewrite Hb.
  unfold set_stack. rewrite Hfail. reflexivity.
Qed.

Lemma step_gt : forall prog st a b rest,
  st_fail st = None ->
  nth_error prog (st_pc st) = Some GT ->
  st_stack st = b :: a :: rest ->
  (length rest < stack_max)%nat ->
  step prog st =
  mkState ((st_pc st + 1)%nat) ((if Z.ltb b a then 1 else 0) :: rest) (st_calls st)
          (st_mem st) (st_out st) ((st_steps st + 1)%nat) None.
Proof.
  intros prog st a b rest Hfail Hnth Hstk Hlen.
  assert (Hb : (length rest <? stack_max)%nat = true)
    by (apply Nat.ltb_lt; exact Hlen).
  unfold step. rewrite Hfail, Hnth.
  unfold tick, advance. rewrite Hstk.
  unfold exec, cmpop, pop1, push1.
  simpl.
  rewrite Hb.
  unfold set_stack. rewrite Hfail. reflexivity.
Qed.

Lemma step_ge : forall prog st a b rest,
  st_fail st = None ->
  nth_error prog (st_pc st) = Some GE ->
  st_stack st = b :: a :: rest ->
  (length rest < stack_max)%nat ->
  step prog st =
  mkState ((st_pc st + 1)%nat) ((if Z.leb b a then 1 else 0) :: rest) (st_calls st)
          (st_mem st) (st_out st) ((st_steps st + 1)%nat) None.
Proof.
  intros prog st a b rest Hfail Hnth Hstk Hlen.
  assert (Hb : (length rest <? stack_max)%nat = true)
    by (apply Nat.ltb_lt; exact Hlen).
  unfold step. rewrite Hfail, Hnth.
  unfold tick, advance. rewrite Hstk.
  unfold exec, cmpop, pop1, push1.
  simpl.
  rewrite Hb.
  unfold set_stack. rewrite Hfail. reflexivity.
Qed.

(* --- boolean comparison agreement (Z.eq_dec vs Z.eqb) --- *)

Lemma eq_dec_eqb : forall x y : Z,
  (if Z.eq_dec x y then 1 else 0) = (if Z.eqb x y then 1 else 0).
Proof.
  intros x y. destruct (Z.eq_dec x y) as [E | E].
  - rewrite (proj2 (Z.eqb_eq x y) E). reflexivity.
  - destruct (Z.eqb x y) eqn:Eb.
    + apply Z.eqb_eq in Eb. contradiction.
    + reflexivity.
Qed.

Lemma ne_dec_negb_eqb : forall x y : Z,
  (if Z.eq_dec x y then 0 else 1) = (if negb (Z.eqb x y) then 1 else 0).
Proof.
  intros x y. destruct (Z.eq_dec x y) as [E | E].
  - rewrite (proj2 (Z.eqb_eq x y) E). reflexivity.
  - destruct (Z.eqb x y) eqn:Eb.
    + apply Z.eqb_eq in Eb. contradiction.
    + reflexivity.
Qed.

(* --- one step for any binary operator --- *)

Lemma step_binop : forall prog st op x y rest v,
  st_fail st = None ->
  nth_error prog (st_pc st) = Some (binop_instr op) ->
  st_stack st = y :: x :: rest ->
  binop_eval op x y = Some v ->
  (length rest < stack_max)%nat ->
  step prog st =
  mkState ((st_pc st + 1)%nat) (v :: rest) (st_calls st)
          (st_mem st) (st_out st) ((st_steps st + 1)%nat) None.
Proof.
  intros prog st op x y rest v Hfail Hnth Hstk Hop Hlen.
  destruct op; simpl in Hop, Hnth.
  - exact (step_add prog st x y rest v Hfail Hnth Hstk Hop Hlen).
  - exact (step_sub prog st x y rest v Hfail Hnth Hstk Hop Hlen).
  - exact (step_mul prog st x y rest v Hfail Hnth Hstk Hop Hlen).
  - exact (step_div prog st x y rest v Hfail Hnth Hstk Hop Hlen).
  - exact (step_mod prog st x y rest v Hfail Hnth Hstk Hop Hlen).
  - inversion Hop. subst v. rewrite eq_dec_eqb.
    exact (step_eq prog st x y rest Hfail Hnth Hstk Hlen).
  - inversion Hop. subst v. rewrite ne_dec_negb_eqb.
    exact (step_ne prog st x y rest Hfail Hnth Hstk Hlen).
  - inversion Hop. subst v. exact (step_lt prog st x y rest Hfail Hnth Hstk Hlen).
  - inversion Hop. subst v. exact (step_le prog st x y rest Hfail Hnth Hstk Hlen).
  - inversion Hop. subst v. exact (step_gt prog st x y rest Hfail Hnth Hstk Hlen).
  - inversion Hop. subst v. exact (step_ge prog st x y rest Hfail Hnth Hstk Hlen).
Qed.

(* --- CALL and RET steps (PH11B-COQ-004) --- *)
(* [step] for CALL: the return address pushed is the already-advanced
   pc (cur+1), and the jump target is the immediate. RET pops that
   address back into pc. *)

Lemma step_call : forall prog st t,
  st_fail st = None ->
  nth_error prog (st_pc st) = Some (CALL t) ->
  valid_target prog t = true ->
  (length (st_calls st) < call_max)%nat ->
  step prog st =
  mkState (Z.to_nat t) (st_stack st) ((st_pc st + 1)%nat :: st_calls st)
          (st_mem st) (st_out st) ((st_steps st + 1)%nat) None.
Proof.
  intros prog st t Hfail Hnth Hvt Hlen.
  assert (Hb : (length (st_calls st) <? call_max)%nat = true)
    by (apply Nat.ltb_lt; exact Hlen).
  unfold step. rewrite Hfail, Hnth.
  unfold tick, advance, exec.
  simpl. rewrite Hvt, Hb, Hfail. reflexivity.
Qed.

Lemma step_ret : forall prog st ret cs,
  st_fail st = None ->
  nth_error prog (st_pc st) = Some RET ->
  st_calls st = ret :: cs ->
  step prog st =
  mkState ret (st_stack st) cs (st_mem st) (st_out st) ((st_steps st + 1)%nat) None.
Proof.
  intros prog st ret cs Hfail Hnth Hcalls.
  unfold step. rewrite Hfail, Hnth.
  unfold tick, advance, exec.
  simpl. rewrite Hcalls, Hfail. reflexivity.
Qed.

Lemma ret_returns : forall prog st ret cs,
  st_fail st = None ->
  nth_error prog (st_pc st) = Some RET ->
  st_calls st = ret :: cs ->
  run 1 prog st =
  mkState ret (st_stack st) cs (st_mem st) (st_out st) ((st_steps st + 1)%nat) None.
Proof.
  intros prog st ret cs Hfail Hnth Hcalls.
  rewrite run_S, Hfail.
  rewrite (step_ret prog st ret cs Hfail Hnth Hcalls).
  reflexivity.
Qed.

(* --- left-nested form of the three-part location lemma --- *)

Lemma nth_error_pre_three_left : forall (A : Type) (pre l1 l2 : list A) (x : A) (rest : list A),
  nth_error ((pre ++ l1) ++ l2 ++ x :: rest)
            ((length pre + length l1 + length l2)%nat) = Some x.
Proof.
  intros A pre l1 l2 x rest.
  rewrite <- (app_assoc pre l1 (l2 ++ x :: rest)).
  apply nth_error_pre_three.
Qed.

(* --- record projection helpers --- *)
(* Rewriting with these reduces a projection of an explicit
   [mkState] to the field value. This is needed because [rewrite]
   on a hypothesis about a projection does not itself reduce the
   projection application in the goal. *)
Lemma st_pc_mkState : forall pc stk cs mem out steps f,
  st_pc (mkState pc stk cs mem out steps f) = pc.
Proof. intros. reflexivity. Qed.
Lemma st_stack_mkState : forall pc stk cs mem out steps f,
  st_stack (mkState pc stk cs mem out steps f) = stk.
Proof. intros. reflexivity. Qed.
Lemma st_mem_mkState : forall pc stk cs mem out steps f,
  st_mem (mkState pc stk cs mem out steps f) = mem.
Proof. intros. reflexivity. Qed.
Lemma st_out_mkState : forall pc stk cs mem out steps f,
  st_out (mkState pc stk cs mem out steps f) = out.
Proof. intros. reflexivity. Qed.
Lemma st_calls_mkState : forall pc stk cs mem out steps f,
  st_calls (mkState pc stk cs mem out steps f) = cs.
Proof. intros. reflexivity. Qed.
Lemma st_steps_mkState : forall pc stk cs mem out steps f,
  st_steps (mkState pc stk cs mem out steps f) = steps.
Proof. intros. reflexivity. Qed.
Lemma st_fail_mkState : forall pc stk cs mem out steps f,
  st_fail (mkState pc stk cs mem out steps f) = f.
Proof. intros. reflexivity. Qed.

(* --- the compiler correctness theorem --- *)

Theorem compile_correct : forall a v,
  eval_aexpr a v ->
  forall pre rest st,
    st_fail st = None ->
    st_pc st = length pre ->
    (length (st_stack st) + asize a <= stack_max)%nat ->
    exists st',
      run (length (compile a)) (pre ++ compile a ++ rest) st = st'
      /\ st_fail st' = None
      /\ st_pc st' = (length pre + length (compile a))%nat
      /\ st_stack st' = v :: st_stack st
      /\ st_mem st' = st_mem st
      /\ st_out st' = st_out st
      /\ st_calls st' = st_calls st
      /\ st_steps st' = (st_steps st + length (compile a))%nat.
Proof.
  intros a v Heval.
  induction Heval as [n Hin | a x v He IH Heq | op a b x y v He1 IH1 He2 IH2 Heq];
    intros pre rest st Hfail Hpc Hlen.
  - (* AInt n *)
    assert (Hcomp : compile (AInt n) = [LIT n]) by reflexivity.
    assert (HlenC : length (compile (AInt n)) = 1%nat) by reflexivity.
    rewrite HlenC, Hcomp.
    assert (Hnth : nth_error (pre ++ [LIT n] ++ rest) (st_pc st) = Some (LIT n)).
    { rewrite Hpc. apply nth_error_pre_single. }
    assert (Hlen' : (length (st_stack st) < stack_max)%nat) by (simpl in Hlen; lia).
    exists (mkState ((st_pc st + 1)%nat) (n :: st_stack st) (st_calls st)
                    (st_mem st) (st_out st) ((st_steps st + 1)%nat) None).
    repeat split.
    + rewrite run_S, Hfail.
      rewrite (step_lit _ _ _ Hfail Hnth Hlen').
      reflexivity.
    + rewrite st_pc_mkState. rewrite Hpc. reflexivity.
  - (* ANeg a' *)
    assert (Hasize : asize (ANeg a) = (1 + asize a)%nat) by reflexivity.
    assert (Hlen' : (length (st_stack st) + asize a <= stack_max)%nat) by lia.
    assert (Hcomp : compile (ANeg a) = compile a ++ [NEG]) by reflexivity.
    rewrite Hcomp.
    rewrite <- (app_assoc (compile a) [NEG] rest).
    assert (HlenC : length (compile a ++ [NEG]) = (length (compile a) + 1)%nat)
      by (rewrite app_length; simpl; lia).
    rewrite HlenC.
    rewrite run_add.
    destruct (IH pre ([NEG] ++ rest) st Hfail Hpc Hlen')
      as [st1 [Hrun1 [Hfail1 [Hpc1 [Hstk1 [Hmem1 [Hout1 [Hcalls1 Hsteps1]]]]]]]].
    rewrite Hrun1.
    assert (Hnth1 : nth_error (pre ++ compile a ++ ([NEG] ++ rest)) (st_pc st1) = Some NEG).
    { rewrite Hpc1. apply nth_error_pre_two. }
    assert (Hlen1 : (length (st_stack st) < stack_max)%nat)
      by (pose proof (asize_pos a); lia).
    exists (mkState ((st_pc st1 + 1)%nat) (v :: st_stack st) (st_calls st1)
                    (st_mem st1) (st_out st1) ((st_steps st1 + 1)%nat) None).
    repeat split.
    + rewrite run_S, Hfail1.
      rewrite (step_neg _ _ _ _ _ Hfail1 Hnth1 Hstk1 Heq Hlen1).
      reflexivity.
    + rewrite st_pc_mkState. rewrite Hpc1. lia.
    + rewrite st_mem_mkState. rewrite Hmem1. reflexivity.
    + rewrite st_out_mkState. rewrite Hout1. reflexivity.
    + rewrite st_calls_mkState. rewrite Hcalls1. reflexivity.
    + rewrite st_steps_mkState. rewrite Hsteps1. lia.
  - (* ABin op a b *)
    assert (Hasize : asize (ABin op a b) = (1 + asize a + asize b)%nat) by reflexivity.
    assert (HposA : (1 <= asize a)%nat) by (apply asize_pos).
    assert (HposB : (1 <= asize b)%nat) by (apply asize_pos).
    assert (HlenA : (length (st_stack st) + asize a <= stack_max)%nat) by lia.
    assert (Hcomp : compile (ABin op a b)
                    = compile a ++ compile b ++ [binop_instr op]) by reflexivity.
    rewrite Hcomp.
    rewrite <- (app_assoc (compile a) (compile b ++ [binop_instr op]) rest).
    rewrite <- (app_assoc (compile b) [binop_instr op] rest).
    assert (HlenC : length (compile a ++ compile b ++ [binop_instr op])
                    = (length (compile a) + length (compile b) + 1)%nat)
      by (rewrite !app_length; simpl; lia).
    rewrite HlenC.
    assert (Hfuel : (length (compile a) + length (compile b) + 1)%nat
                    = (length (compile a) + (length (compile b) + 1)%nat)%nat) by lia.
    rewrite Hfuel, run_add.
    destruct (IH1 pre (compile b ++ [binop_instr op] ++ rest) st Hfail Hpc HlenA)
      as [st1 [Hrun1 [Hfail1 [Hpc1 [Hstk1 [Hmem1 [Hout1 [Hcalls1 Hsteps1]]]]]]]].
    rewrite Hrun1, run_add.
    assert (Hpc1' : st_pc st1 = length (pre ++ compile a))
      by (rewrite app_length; exact Hpc1).
    assert (HlenB : (length (st_stack st1) + asize b <= stack_max)%nat)
      by (rewrite Hstk1; simpl; lia).
    rewrite (app_assoc pre (compile a)
                         (compile b ++ ([binop_instr op] ++ rest))).
    destruct (IH2 (pre ++ compile a) ([binop_instr op] ++ rest) st1
                  Hfail1 Hpc1' HlenB)
      as [st2 [Hrun2 [Hfail2 [Hpc2 [Hstk2 [Hmem2 [Hout2 [Hcalls2 Hsteps2]]]]]]]].
    rewrite Hrun2.
    assert (Hstk2' : st_stack st2 = y :: x :: st_stack st)
      by (rewrite Hstk2, Hstk1; reflexivity).
    assert (Hnth2 : nth_error ((pre ++ compile a) ++ compile b
                               ++ ([binop_instr op] ++ rest))
                              (st_pc st2) = Some (binop_instr op)).
    { rewrite Hpc2, app_length. apply nth_error_pre_three_left. }
    assert (Hlen2 : (length (st_stack st) < stack_max)%nat) by lia.
    exists (mkState ((st_pc st2 + 1)%nat) (v :: st_stack st) (st_calls st2)
                    (st_mem st2) (st_out st2) ((st_steps st2 + 1)%nat) None).
    repeat split.
    + rewrite run_S, Hfail2.
      rewrite (step_binop _ _ _ _ _ _ _ Hfail2 Hnth2 Hstk2' Heq Hlen2).
      reflexivity.
    + rewrite st_pc_mkState. rewrite Hpc2, app_length. lia.
    + rewrite st_mem_mkState. rewrite Hmem2, Hmem1. reflexivity.
    + rewrite st_out_mkState. rewrite Hout2, Hout1. reflexivity.
    + rewrite st_calls_mkState. rewrite Hcalls2, Hcalls1. reflexivity.
    + rewrite st_steps_mkState. rewrite Hsteps2, Hsteps1. lia.
Qed.

(* --- the pc = 0 corollary (the form a user applies) --- *)

Corollary compile_correct_0 : forall a v rest st,
  eval_aexpr a v ->
  st_fail st = None ->
  st_pc st = 0%nat ->
  (length (st_stack st) + asize a <= stack_max)%nat ->
  exists st',
    run (length (compile a)) (compile a ++ rest) st = st'
    /\ st_fail st' = None
    /\ st_pc st' = length (compile a)
    /\ st_stack st' = v :: st_stack st
    /\ st_mem st' = st_mem st
    /\ st_out st' = st_out st
    /\ st_calls st' = st_calls st
    /\ st_steps st' = (st_steps st + length (compile a))%nat.
Proof.
  intros a v rest st Heval Hfail Hpc Hlen.
  destruct (compile_correct a v Heval [] rest st Hfail Hpc Hlen)
    as [st' [Hrun [Hf [Hpc' [Hs [Hm [Ho [Hc Hsteps]]]]]]]].
  exists st'. repeat split.
  - rewrite app_nil_l in Hrun. exact Hrun.
  - exact Hf.
  - simpl in Hpc'. exact Hpc'.
  - exact Hs.
  - exact Hm.
  - exact Ho.
  - exact Hc.
  - exact Hsteps.
Qed.

(* --- compiling argument lists and the conditional call theorem --- *)
(* (PH11B-COQ-004) *)

Inductive eval_aexpr_list : list aexpr -> list Z -> Prop :=
  | EAL_Nil : eval_aexpr_list [] []
  | EAL_Cons : forall a args v vs,
      eval_aexpr a v -> eval_aexpr_list args vs ->
      eval_aexpr_list (a :: args) (v :: vs).

Fixpoint compile_list (args : list aexpr) : list instr :=
  match args with
  | [] => []
  | a :: rest => compile a ++ compile_list rest
  end.

Fixpoint asize_list (args : list aexpr) : nat :=
  match args with
  | [] => 0%nat
  | a :: rest => (asize a + asize_list rest)%nat
  end.

Lemma compile_list_correct : forall args vs,
  eval_aexpr_list args vs ->
  forall pre rest st,
    st_fail st = None ->
    st_pc st = length pre ->
    (length (st_stack st) + asize_list args <= stack_max)%nat ->
    exists st',
      run (length (compile_list args)) (pre ++ compile_list args ++ rest) st = st'
      /\ st_fail st' = None
      /\ st_pc st' = (length pre + length (compile_list args))%nat
      /\ st_stack st' = rev vs ++ st_stack st
      /\ st_mem st' = st_mem st
      /\ st_out st' = st_out st
      /\ st_calls st' = st_calls st
      /\ st_steps st' = (st_steps st + length (compile_list args))%nat.
Proof.
  intros args vs Heval.
  induction Heval as [| a args v vs He Hevs IH];
    intros pre rest st Hfail Hpc Hlen.
  - (* [] *)
    exists st.
    assert (Hcl : compile_list [] = []) by reflexivity.
    rewrite Hcl. simpl.
    repeat split.
    + exact Hfail.
    + rewrite Hpc. lia.
    + lia.
  - (* a :: args *)
    assert (Hcl : compile_list (a :: args) = compile a ++ compile_list args)
      by reflexivity.
    rewrite Hcl.
    assert (HlenA : (length (st_stack st) + asize a <= stack_max)%nat)
      by (simpl in Hlen; pose proof (asize_pos a); lia).
    rewrite <- (app_assoc (compile a) (compile_list args) rest).
    assert (HlenC : length (compile a ++ compile_list args)
                    = (length (compile a) + length (compile_list args))%nat)
      by (rewrite app_length; reflexivity).
    rewrite HlenC.
    destruct (compile_correct a v He pre (compile_list args ++ rest) st
                Hfail Hpc HlenA)
      as [st1 [Hrun1 [Hfail1 [Hpc1 [Hstk1 [Hmem1 [Hout1 [Hcalls1 Hsteps1]]]]]]]].
    rewrite run_add, Hrun1.
    assert (Hpc1' : st_pc st1 = length (pre ++ compile a))
      by (rewrite app_length; exact Hpc1).
    assert (HlenB : (length (st_stack st1) + asize_list args <= stack_max)%nat)
      by (rewrite Hstk1; simpl in Hlen; pose proof (asize_pos a); simpl; lia).
    destruct (IH (pre ++ compile a) rest st1 Hfail1 Hpc1' HlenB)
      as [st2 [Hrun2 [Hfail2 [Hpc2 [Hstk2 [Hmem2 [Hout2 [Hcalls2 Hsteps2]]]]]]]].
    exists st2. repeat split.
    + rewrite (app_assoc pre (compile a) (compile_list args ++ rest)).
      rewrite Hrun2. reflexivity.
    + exact Hfail2.
    + rewrite app_length in Hpc2. rewrite Hpc2. lia.
    + rewrite Hstk2, Hstk1. simpl. rewrite <- app_assoc. reflexivity.
    + rewrite Hmem2, Hmem1. reflexivity.
    + rewrite Hout2, Hout1. reflexivity.
    + rewrite Hcalls2, Hcalls1. reflexivity.
    + rewrite Hsteps2, Hsteps1. lia.
Qed.

(* The conditional call theorem. Layout of the program:
     pre ++ compile_list args ++ [CALL t] ++ post ++ callee_code
   where t points at the callee region and the return address is
   the first instruction of [post]. The callee region's behaviour
   is an explicit hypothesis: from the entry state it runs for
   [fuel_callee] steps and ends at the return pc with [r] on the
   stack and the call stack restored. That hypothesis is exactly
   what PH11B-COQ-006 discharges for a compiled statement body. *)

Theorem call_correct : forall (args : list aexpr) (vs : list Z)
    (pre post callee_code : list instr) (st : state) (r : Z)
    (fuel_callee : nat),
  eval_aexpr_list args vs ->
  st_fail st = None ->
  st_pc st = length pre ->
  (length (st_stack st) + asize_list args <= stack_max)%nat ->
  (length (st_calls st) < call_max)%nat ->
  (0 < length callee_code)%nat ->
  (forall st_entry,
     st_fail st_entry = None ->
     st_pc st_entry = (length pre + length (compile_list args) + 1 + length post)%nat ->
     st_stack st_entry = rev vs ++ st_stack st ->
     st_calls st_entry = ((length pre + length (compile_list args) + 1)%nat :: st_calls st) ->
     st_mem st_entry = st_mem st ->
     st_out st_entry = st_out st ->
     exists st_ret,
       run fuel_callee
           (pre ++ compile_list args ++
            [CALL (Z.of_nat (length pre + length (compile_list args) + 1 + length post))] ++
            post ++ callee_code)
           st_entry = st_ret
       /\ st_fail st_ret = None
       /\ st_pc st_ret = (length pre + length (compile_list args) + 1)%nat
       /\ st_stack st_ret = r :: st_stack st
       /\ st_calls st_ret = st_calls st
       /\ st_mem st_ret = st_mem st
       /\ st_out st_ret = st_out st) ->
  exists st',
    run (length (compile_list args) + 1 + fuel_callee)
        (pre ++ compile_list args ++
         [CALL (Z.of_nat (length pre + length (compile_list args) + 1 + length post))] ++
         post ++ callee_code)
        st = st'
    /\ st_fail st' = None
    /\ st_pc st' = (length pre + length (compile_list args) + 1)%nat
    /\ st_stack st' = r :: st_stack st
    /\ st_mem st' = st_mem st
    /\ st_out st' = st_out st
    /\ st_calls st' = st_calls st.
Proof.
  intros args vs pre post callee_code st r fuel_callee
         Heval Hfail Hpc Hlen Hcalls Hcode Hcallee.
  set (A := compile_list args) in *.
  set (t := Z.of_nat (length pre + length A + 1 + length post)) in *.
  set (P := pre ++ A ++ [CALL t] ++ post ++ callee_code) in *.
  (* Run the arguments. *)
  assert (HrunA : exists st1,
    run (length A) P st = st1
    /\ st_fail st1 = None
    /\ st_pc st1 = (length pre + length A)%nat
    /\ st_stack st1 = rev vs ++ st_stack st
    /\ st_mem st1 = st_mem st
    /\ st_out st1 = st_out st
    /\ st_calls st1 = st_calls st
    /\ st_steps st1 = (st_steps st + length A)%nat).
  { destruct (compile_list_correct args vs Heval pre
                ([CALL t] ++ post ++ callee_code) st
                Hfail Hpc Hlen)
      as [st1 [Hr1 [Hf1 [Hp1 [Hs1 [Hm1 [Ho1 [Hc1 Hsteps1]]]]]]]].
    exists st1. repeat split.
    - exact Hr1.
    - exact Hf1.
    - exact Hp1.
    - exact Hs1.
    - exact Hm1.
    - exact Ho1.
    - exact Hc1.
    - exact Hsteps1. }
  destruct HrunA as [st1 [Hr1 [Hf1 [Hp1 [Hs1 [Hm1 [Ho1 [Hc1 _]]]]]]]].
  (* The CALL instruction sits at pc = length pre + length A. *)
  assert (Hnth : nth_error P (st_pc st1) = Some (CALL t)).
  { unfold P. rewrite Hp1. rewrite <- app_length.
    rewrite (app_assoc pre A ([CALL t] ++ post ++ callee_code)).
    apply nth_error_pre_single. }
  (* The target is valid: the callee region is non-empty. *)
  assert (Hvt : valid_target P t = true).
  { unfold valid_target. rewrite andb_true_iff.
    split.
    - unfold t. rewrite Z.leb_le. lia.
    - unfold t. rewrite Z.ltb_lt. apply Nat2Z.inj_lt. unfold P.
      rewrite !app_length. simpl. lia. }
  (* The CALL step, and the entry state it produces. *)
  assert (Ht : Z.to_nat t = (length pre + length A + 1 + length post)%nat).
  { unfold t. apply Nat2Z.id. }
  assert (Hentry : step P st1 =
    mkState (length pre + length A + 1 + length post)%nat
            (rev vs ++ st_stack st)
            ((length pre + length A + 1)%nat :: st_calls st)
            (st_mem st) (st_out st) ((st_steps st1 + 1)%nat) None).
  { assert (Hcall : step P st1 =
      mkState (Z.to_nat t) (st_stack st1) ((st_pc st1 + 1)%nat :: st_calls st1)
              (st_mem st1) (st_out st1) ((st_steps st1 + 1)%nat) None).
    { apply (step_call P st1 t Hf1 Hnth Hvt).
      rewrite Hc1. exact Hcalls. }
    rewrite Hcall, Hs1, Hp1, Hc1, Hm1, Ho1, Ht. reflexivity. }
  (* Run the callee region from the entry state. *)
  destruct (Hcallee
    (mkState (length pre + length A + 1 + length post)%nat
             (rev vs ++ st_stack st)
             ((length pre + length A + 1)%nat :: st_calls st)
             (st_mem st) (st_out st) ((st_steps st1 + 1)%nat) None)
    eq_refl eq_refl eq_refl eq_refl eq_refl eq_refl)
    as [st_ret [HrunR [HfR [HpR [HsR [HcR [HmR HoR]]]]]]].
  (* Combine: arguments, then CALL, then the callee region. *)
  exists st_ret. repeat split.
  - assert (Hfuel : (length A + 1 + fuel_callee)%nat
                    = (length A + (1 + fuel_callee))%nat) by lia.
    rewrite Hfuel, run_add, Hr1.
    change (1 + fuel_callee)%nat with (S fuel_callee).
    rewrite run_S, Hf1, Hentry.
    exact HrunR.
  - exact HfR.
  - exact HpR.
  - exact HsR.
  - exact HmR.
  - exact HoR.
  - exact HcR.
Qed.
