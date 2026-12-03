(* Phase 11.B — Coq: compiler correctness for the arithmetic subset. *)
(* SPDX-License-Identifier: AGPL-3.0-only *)
(*
   The ML compiler lowers admitted source programs to the actual
   P-machine instruction set. This file proves that the lowering
   is correct for the arithmetic-expression subset, defined by
   [aexpr]: integer literals, variables (memory slots, PH11B-COQ-006
   step 1), unary minus, and the eleven binary operators. The proof
   is by induction on the big-step evaluation derivation of
   [eval_aexpr], using the fuel-splitting lemma [run_add] and the
   exact step semantics of OperationalSemantics.v. The subset is
   explicit: arrays and statements are NOT covered here (the
   statement semantics is PH11B-COQ-006, steps 2-3). Function calls
   are covered by [call_correct] (PH11B-COQ-004, discharged):
   argument lists compile by [compile_list_correct], [step_call]/
   [step_ret] compute the CALL/RET steps, and the callee region's
   behaviour is an explicit hypothesis of the theorem. NOTE (COQ-006
   finding, kernel-checked in scratch): that hypothesis also demands
   the callee leave memory unchanged, which a compiled prologue STO
   does not satisfy (storing an argument that differs from the
   slot's prior content changes memory); the discharge therefore
   goes through a generalized call theorem carrying the body's
   memory effect, proved with the step-2 callee behaviour. Stack
   space is bounded by [asize]: the initial stack plus the size of
   the expression must fit in [stack_max].
*)

From Coq Require Import ZArith List Bool Lia.
Require Import Phase11B.MachineState Phase11B.Int64Semantics Phase11B.TypedIR Phase11B.SchemeSemantics Phase11B.OperationalSemantics.
Import ListNotations.
Open Scope Z_scope.

(* --- the arithmetic-expression subset --- *)

Inductive aexpr : Type :=
  | AInt : Z -> aexpr
  | AVar : nat -> aexpr
  | ANeg : aexpr -> aexpr
  | ABin : binop -> aexpr -> aexpr -> aexpr.

Fixpoint aexpr_to_expr (a : aexpr) : expr :=
  match a with
  | AInt n => EInt n
  | AVar s => EVar s
  | ANeg a' => ENeg (aexpr_to_expr a')
  | ABin op a' b' => EBin op (aexpr_to_expr a') (aexpr_to_expr b')
  end.

Fixpoint asize (a : aexpr) : nat :=
  match a with
  | AInt _ => 1
  | AVar _ => 1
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
  | AVar s => [LOD (Z.of_nat s)]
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
(* Evaluation is relative to a memory function: a variable reads
   its slot. The variable case requires the slot to be in range
   (the LOD it compiles to faults otherwise), matching the
   machine's address check. *)

Fixpoint aexpr_vars (a : aexpr) : list nat :=
  match a with
  | AInt _ => []
  | AVar s => [s]
  | ANeg a' => aexpr_vars a'
  | ABin _ a' b' => aexpr_vars a' ++ aexpr_vars b'
  end.

Inductive eval_aexpr : (nat -> Z) -> aexpr -> Z -> Prop :=
  | EA_Int : forall mem n,
      in_int64 n ->
      eval_aexpr mem (AInt n) n
  | EA_Var : forall mem s,
      (s < 4096)%nat ->
      eval_aexpr mem (AVar s) (mem s)
  | EA_Neg : forall mem a x v,
      eval_aexpr mem a x ->
      checked_neg x = Some v ->
      eval_aexpr mem (ANeg a) v
  | EA_Bin : forall mem op a b x y v,
      eval_aexpr mem a x ->
      eval_aexpr mem b y ->
      binop_eval op x y = Some v ->
      eval_aexpr mem (ABin op a b) v.

(* --- inversion lemmas --- *)

Lemma eval_aexpr_int_inv : forall mem n v,
  eval_aexpr mem (AInt n) v -> v = n /\ in_int64 n.
Proof.
  intros mem n v H. inversion H. subst. split; [reflexivity | assumption].
Qed.

Lemma eval_aexpr_var_inv : forall mem s v,
  eval_aexpr mem (AVar s) v -> v = mem s /\ (s < 4096)%nat.
Proof.
  intros mem s v H. inversion H. subst. split; [reflexivity | assumption].
Qed.

Lemma eval_aexpr_neg_inv : forall mem a v,
  eval_aexpr mem (ANeg a) v ->
  exists x v', v = v' /\ eval_aexpr mem a x /\ checked_neg x = Some v'.
Proof.
  intros mem a v H. inversion H. subst.
  eexists. eexists. repeat split; eauto.
Qed.

Lemma eval_aexpr_bin_inv : forall mem op a b v,
  eval_aexpr mem (ABin op a b) v ->
  exists x y v', v = v' /\ eval_aexpr mem a x /\ eval_aexpr mem b y
                 /\ binop_eval op x y = Some v'.
Proof.
  intros mem op a b v H. inversion H. subst.
  eexists. eexists. eexists. repeat split; eauto.
Qed.

(* --- determinism of the arithmetic evaluation --- *)

Lemma eval_aexpr_det : forall mem a v1 v2,
  eval_aexpr mem a v1 -> eval_aexpr mem a v2 -> v1 = v2.
Proof.
  intros mem a v1 v2 H1. revert v2.
  induction H1 as [mem n Hin | mem s Hs | mem a x v He IH Heq
                  | mem op a b x y v He1 IH1 He2 IH2 Heq];
    intros v2 H2.
  - apply eval_aexpr_int_inv in H2. destruct H2 as [H2 _]. congruence.
  - apply eval_aexpr_var_inv in H2. destruct H2 as [H2 _]. congruence.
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
(* The environment must agree with memory on every slot the
   expression reads; slots it never reads are unconstrained. *)

Lemma eval_aexpr_sound : forall mem a v,
  eval_aexpr mem a v ->
  forall env fenv,
    (forall s, In s (aexpr_vars a) -> env s = Some (VInt (mem s))) ->
    eval_expr env fenv (aexpr_to_expr a) (VInt v).
Proof.
  intros mem a v H. induction H as
    [mem n Hin | mem s Hs | mem a x v He IH Heq
    | mem op a b x y v He1 IH1 He2 IH2 Heq];
    intros env fenv Hreads.
  - simpl. apply Ev_Int. exact Hin.
  - simpl. apply Ev_Var. apply Hreads. simpl. left. reflexivity.
  - simpl. apply Ev_Neg with (a := x).
    + apply IH. exact Hreads.
    + exact Heq.
  - simpl. apply Ev_Bin with (va := x) (vb := y).
    + apply IH1. intros s Hin. apply Hreads. apply in_or_app. left. exact Hin.
    + apply IH2. intros s Hin. apply Hreads. apply in_or_app. right. exact Hin.
    + exact Heq.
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

Lemma step_lod : forall prog st s,
  st_fail st = None ->
  nth_error prog (st_pc st) = Some (LOD (Z.of_nat s)) ->
  (s < 4096)%nat ->
  (length (st_stack st) < stack_max)%nat ->
  step prog st =
  mkState ((st_pc st + 1)%nat) (st_mem st s :: st_stack st) (st_calls st)
          (st_mem st) (st_out st) ((st_steps st + 1)%nat) None.
Proof.
  intros prog st s Hfail Hnth Hs Hlen.
  assert (Hb : (length (st_stack st) <? stack_max)%nat = true)
    by (apply Nat.ltb_lt; exact Hlen).
  assert (Haddr : ((0 <=? Z.of_nat s) && (Z.of_nat s <? 4096))%Z = true).
  { apply andb_true_iff. split.
    - apply Z.leb_le. apply Nat2Z.is_nonneg.
    - assert (Hlt : (Z.of_nat s < 4096)%Z) by lia.
      apply Z.ltb_lt. exact Hlt. }
  assert (Hnat : Z.to_nat (Z.of_nat s) = s) by (apply Nat2Z.id).
  unfold step. rewrite Hfail, Hnth.
  unfold tick, advance.
  unfold exec, push1.
  simpl.
  rewrite Haddr, Hnat, Hb.
  unfold set_stack. rewrite Hfail. reflexivity.
Qed.

Lemma step_sto : forall prog st a v rest_stk,
  st_fail st = None ->
  nth_error prog (st_pc st) = Some (STO a) ->
  ((0 <=? a) && (a <? 4096))%Z = true ->
  st_stack st = v :: rest_stk ->
  step prog st =
  mkState ((st_pc st + 1)%nat) rest_stk (st_calls st)
          (mem_update (st_mem st) (Z.to_nat a) v) (st_out st)
          ((st_steps st + 1)%nat) None.
Proof.
  intros prog st a v rest_stk Hfail Hnth Haddr Hstk.
  unfold step. rewrite Hfail, Hnth.
  unfold tick, advance.
  unfold exec, pop1.
  simpl.
  rewrite Haddr, Hstk.
  unfold set_mem, set_stack. rewrite Hfail. reflexivity.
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

Theorem compile_correct : forall mem a v,
  eval_aexpr mem a v ->
  forall pre rest st,
    mem = st_mem st ->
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
  intros mem a v Heval.
  induction Heval as [mem n Hin | mem s Hs | mem a x v He IH Heq | mem op a b x y v He1 IH1 He2 IH2 Heq];
    intros pre rest st Hmem Hfail Hpc Hlen.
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
  - (* AVar s *)
    subst mem.
    assert (Hcomp : compile (AVar s) = [LOD (Z.of_nat s)]) by reflexivity.
    assert (HlenC : length (compile (AVar s)) = 1%nat) by reflexivity.
    rewrite HlenC, Hcomp.
    assert (Hnth : nth_error (pre ++ [LOD (Z.of_nat s)] ++ rest) (st_pc st)
                   = Some (LOD (Z.of_nat s))).
    { rewrite Hpc. apply nth_error_pre_single. }
    assert (Hlen' : (length (st_stack st) < stack_max)%nat) by (simpl in Hlen; lia).
    exists (mkState ((st_pc st + 1)%nat) (st_mem st s :: st_stack st) (st_calls st)
                    (st_mem st) (st_out st) ((st_steps st + 1)%nat) None).
    repeat split.
    + rewrite run_S, Hfail.
      rewrite (step_lod _ _ _ Hfail Hnth Hs Hlen').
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
    destruct (IH pre ([NEG] ++ rest) st Hmem Hfail Hpc Hlen')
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
    destruct (IH1 pre (compile b ++ [binop_instr op] ++ rest) st Hmem Hfail Hpc HlenA)
      as [st1 [Hrun1 [Hfail1 [Hpc1 [Hstk1 [Hmem1 [Hout1 [Hcalls1 Hsteps1]]]]]]]].
    rewrite Hrun1, run_add.
    assert (Hpc1' : st_pc st1 = length (pre ++ compile a))
      by (rewrite app_length; exact Hpc1).
    assert (HlenB : (length (st_stack st1) + asize b <= stack_max)%nat)
      by (rewrite Hstk1; simpl; lia).
    assert (Hmem1' : mem = st_mem st1) by (rewrite Hmem1; exact Hmem).
    rewrite (app_assoc pre (compile a)
                         (compile b ++ ([binop_instr op] ++ rest))).
    destruct (IH2 (pre ++ compile a) ([binop_instr op] ++ rest) st1
                  Hmem1' Hfail1 Hpc1' HlenB)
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

Corollary compile_correct_0 : forall mem a v rest st,
  eval_aexpr mem a v ->
  mem = st_mem st ->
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
  intros mem a v rest st Heval Hmem Hfail Hpc Hlen.
  destruct (compile_correct mem a v Heval [] rest st Hmem Hfail Hpc Hlen)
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

Inductive eval_aexpr_list : (nat -> Z) -> list aexpr -> list Z -> Prop :=
  | EAL_Nil : forall mem, eval_aexpr_list mem [] []
  | EAL_Cons : forall mem a args v vs,
      eval_aexpr mem a v -> eval_aexpr_list mem args vs ->
      eval_aexpr_list mem (a :: args) (v :: vs).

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

Lemma compile_list_correct : forall mem args vs,
  eval_aexpr_list mem args vs ->
  forall pre rest st,
    mem = st_mem st ->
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
  intros mem args vs Heval.
  induction Heval as [mem | mem a args v vs He Hevs IH];
    intros pre rest st Hmem Hfail Hpc Hlen.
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
    destruct (compile_correct mem a v He pre (compile_list args ++ rest) st
                Hmem Hfail Hpc HlenA)
      as [st1 [Hrun1 [Hfail1 [Hpc1 [Hstk1 [Hmem1 [Hout1 [Hcalls1 Hsteps1]]]]]]]].
    rewrite run_add, Hrun1.
    assert (Hpc1' : st_pc st1 = length (pre ++ compile a))
      by (rewrite app_length; exact Hpc1).
    assert (HlenB : (length (st_stack st1) + asize_list args <= stack_max)%nat)
      by (rewrite Hstk1; simpl in Hlen; pose proof (asize_pos a); simpl; lia).
    assert (Hmem1' : mem = st_mem st1) by (rewrite Hmem1; exact Hmem).
    destruct (IH (pre ++ compile a) rest st1 Hmem1' Hfail1 Hpc1' HlenB)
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
  eval_aexpr_list (st_mem st) args vs ->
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
  { destruct (compile_list_correct (st_mem st) args vs Heval pre
                ([CALL t] ++ post ++ callee_code) st
                eq_refl Hfail Hpc Hlen)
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


(* ============================================================ *)
(* PH11B-COQ-006, step 2: single-return bodies.                *)
(*                                                              *)
(* A compiled single-return body is a prologue of STOs (one    *)
(* per parameter, last parameter first, matching the ML         *)
(* lowering's [gen_function]) followed by the compiled return   *)
(* expression and RET. The prologue stores each argument into   *)
(* its parameter slot, so the body's memory effect is exactly   *)
(* that chain of stores -- it is NOT the identity, which is     *)
(* why the literal callee hypothesis of [call_correct] (memory  *)
(* unchanged) cannot hold for parameterized bodies. The         *)
(* generalized theorem [call_correct_mem] carries the body's    *)
(* memory effect as a function [f]; [call_single_return]        *)
(* discharges the generalized hypothesis for this class.        *)
(* ============================================================ *)

Definition prologue (slots : list nat) : list instr :=
  map (fun s => STO (Z.of_nat s)) (rev slots).

Fixpoint store_list (pairs : list (nat * Z)) (m : nat -> Z) : nat -> Z :=
  match pairs with
  | [] => m
  | (s, v) :: pairs' => store_list pairs' (mem_update m s v)
  end.

Definition prologue_mem (slots : list nat) (vs : list Z) (m : nat -> Z) : nat -> Z :=
  store_list (combine (rev slots) (rev vs)) m.

Lemma map_fst_combine : forall (l1 : list nat) (l2 : list Z),
  length l1 = length l2 -> map fst (combine l1 l2) = l1.
Proof.
  induction l1 as [| x l1 IH]; intros l2 Hlen.
  - destruct l2; [reflexivity | discriminate].
  - destruct l2 as [| y l2]; [discriminate |].
    simpl. f_equal. apply IH. simpl in Hlen. lia.
Qed.

Lemma map_snd_combine : forall (l1 : list nat) (l2 : list Z),
  length l1 = length l2 -> map snd (combine l1 l2) = l2.
Proof.
  induction l1 as [| x l1 IH]; intros l2 Hlen.
  - destruct l2; [reflexivity | discriminate].
  - destruct l2 as [| y l2]; [discriminate |].
    simpl. f_equal. apply IH. simpl in Hlen. lia.
Qed.

(* Running a list of STOs pops one value per store. *)

Lemma run_stos : forall (pairs : list (nat * Z)) (below : list Z)
    (pre rest : list instr) (st : state) (m0 : nat -> Z),
  (forall s, In s (map fst pairs) -> (s < 4096)%nat) ->
  st_fail st = None ->
  st_pc st = length pre ->
  st_stack st = map snd pairs ++ below ->
  st_mem st = m0 ->
  exists st',
    run (length pairs)
        (pre ++ map (fun s => STO (Z.of_nat s)) (map fst pairs) ++ rest) st = st'
    /\ st_fail st' = None
    /\ st_pc st' = (length pre + length pairs)%nat
    /\ st_stack st' = below
    /\ st_mem st' = store_list pairs m0
    /\ st_out st' = st_out st
    /\ st_calls st' = st_calls st
    /\ st_steps st' = (st_steps st + length pairs)%nat.
Proof.
  induction pairs as [| [s v] pairs' IH]; intros below pre rest st m0 Hrange Hfail Hpc Hstk Hmem.
  - (* [] *)
    exists st. simpl. repeat split.
    + exact Hfail.
    + rewrite Hpc. lia.
    + exact Hstk.
    + exact Hmem.
    + lia.
  - (* (s, v) :: pairs' *)
    assert (Hs : (s < 4096)%nat).
    { apply Hrange. simpl. left. reflexivity. }
    assert (Haddr : ((0 <=? Z.of_nat s) && (Z.of_nat s <? 4096))%Z = true).
    { apply andb_true_iff. split.
      - apply Z.leb_le. apply Nat2Z.is_nonneg.
      - assert (Hlt : (Z.of_nat s < 4096)%Z) by lia.
        apply Z.ltb_lt. exact Hlt. }
    (* P0 is the goal's program; P1 isolates the first STO as a
       singleton so [nth_error_pre_single] applies; P2 is the
       left-associated form the induction hypothesis needs. All
       three are convertible, so the equalities are [reflexivity]
       or one [app_assoc]. *)
    assert (Hprog1 : (pre ++ map (fun s0 => STO (Z.of_nat s0))
                                (map fst ((s, v) :: pairs')) ++ rest)
                   = (pre ++ [STO (Z.of_nat s)] ++
                      (map (fun s0 => STO (Z.of_nat s0)) (map fst pairs') ++ rest)))
      by reflexivity.
    assert (Hprog2 : (pre ++ [STO (Z.of_nat s)] ++
                      (map (fun s0 => STO (Z.of_nat s0)) (map fst pairs') ++ rest))
                   = ((pre ++ [STO (Z.of_nat s)]) ++
                      map (fun s0 => STO (Z.of_nat s0)) (map fst pairs') ++ rest))
      by (rewrite app_assoc; reflexivity).
    assert (Hnth : nth_error
                     (pre ++ [STO (Z.of_nat s)] ++
                      (map (fun s0 => STO (Z.of_nat s0)) (map fst pairs') ++ rest))
                     (st_pc st) = Some (STO (Z.of_nat s))).
    { rewrite Hpc. apply nth_error_pre_single. }
    simpl in Hstk.
    assert (Hstep : step
                     (pre ++ [STO (Z.of_nat s)] ++
                      (map (fun s0 => STO (Z.of_nat s0)) (map fst pairs') ++ rest)) st =
      mkState ((st_pc st + 1)%nat) (map snd pairs' ++ below) (st_calls st)
              (mem_update m0 s v) (st_out st) ((st_steps st + 1)%nat) None).
    { rewrite (step_sto _ _ _ _ _ Hfail Hnth Haddr Hstk).
      rewrite Hmem, Nat2Z.id. reflexivity. }
    assert (Hrun1 : run 1
                     (pre ++ [STO (Z.of_nat s)] ++
                      (map (fun s0 => STO (Z.of_nat s0)) (map fst pairs') ++ rest)) st =
      mkState ((st_pc st + 1)%nat) (map snd pairs' ++ below) (st_calls st)
              (mem_update m0 s v) (st_out st) ((st_steps st + 1)%nat) None).
    { rewrite run_S, Hfail. exact Hstep. }
    assert (Htail : exists st',
      run (length pairs')
          ((pre ++ [STO (Z.of_nat s)]) ++
           map (fun s0 => STO (Z.of_nat s0)) (map fst pairs') ++ rest)
          (mkState ((st_pc st + 1)%nat) (map snd pairs' ++ below) (st_calls st)
                   (mem_update m0 s v) (st_out st) ((st_steps st + 1)%nat) None) = st'
      /\ st_fail st' = None
      /\ st_pc st' = (length (pre ++ [STO (Z.of_nat s)]) + length pairs')%nat
      /\ st_stack st' = below
      /\ st_mem st' = store_list pairs' (mem_update m0 s v)
      /\ st_out st' = st_out st
      /\ st_calls st' = st_calls st
      /\ st_steps st' = ((st_steps st + 1) + length pairs')%nat).
    { apply (IH below (pre ++ [STO (Z.of_nat s)]) rest
               (mkState ((st_pc st + 1)%nat) (map snd pairs' ++ below) (st_calls st)
                        (mem_update m0 s v) (st_out st) ((st_steps st + 1)%nat) None)
               (mem_update m0 s v)).
      - intros s0 Hin. apply Hrange. simpl. right. exact Hin.
      - reflexivity.
      - rewrite st_pc_mkState. rewrite Hpc, app_length. simpl. lia.
      - reflexivity.
      - reflexivity. }
    destruct Htail as [st' [HrunT [HfT [HpT [HsT [HmT [HoT [HcT HstepsT]]]]]]]].
    exists st'. repeat split.
    + rewrite Hprog1.
      assert (Hfuel : (length ((s, v) :: pairs'))%nat = (1 + length pairs')%nat)
        by reflexivity.
      rewrite Hfuel, run_add, Hrun1, Hprog2.
      exact HrunT.
    + exact HfT.
    + rewrite HpT. rewrite !app_length. simpl. lia.
    + exact HsT.
    + exact HmT.
    + exact HoT.
    + exact HcT.
    + rewrite HstepsT. simpl. lia.
Qed.

Lemma prologue_correct : forall (slots : list nat) (vs : list Z) (m0 : nat -> Z)
    (below : list Z) (pre rest : list instr) (st : state),
  length slots = length vs ->
  (forall s, In s slots -> (s < 4096)%nat) ->
  st_fail st = None ->
  st_pc st = length pre ->
  st_stack st = rev vs ++ below ->
  st_mem st = m0 ->
  exists st',
    run (length slots) (pre ++ prologue slots ++ rest) st = st'
    /\ st_fail st' = None
    /\ st_pc st' = (length pre + length slots)%nat
    /\ st_stack st' = below
    /\ st_mem st' = prologue_mem slots vs m0
    /\ st_out st' = st_out st
    /\ st_calls st' = st_calls st
    /\ st_steps st' = (st_steps st + length slots)%nat.
Proof.
  intros slots vs m0 below pre rest st Hlen Hrange Hfail Hpc Hstk Hmem.
  assert (Hfst : map fst (combine (rev slots) (rev vs)) = rev slots).
  { apply map_fst_combine. rewrite !rev_length. exact Hlen. }
  assert (Hsnd : map snd (combine (rev slots) (rev vs)) = rev vs).
  { apply map_snd_combine. rewrite !rev_length. exact Hlen. }
  assert (Hclen : length (combine (rev slots) (rev vs)) = length slots).
  { rewrite combine_length, !rev_length. lia. }
  assert (Hrange' : forall s, In s (map fst (combine (rev slots) (rev vs))) -> (s < 4096)%nat).
  { intros s Hin. rewrite Hfst in Hin. rewrite <- in_rev in Hin.
    apply Hrange. exact Hin. }
  assert (Hstk' : st_stack st = map snd (combine (rev slots) (rev vs)) ++ below).
  { rewrite Hsnd. exact Hstk. }
  destruct (run_stos (combine (rev slots) (rev vs)) below pre rest st m0
              Hrange' Hfail Hpc Hstk' Hmem)
    as [st' [Hrun [Hf [Hp [Hs [Hm [Ho [Hc Hsteps]]]]]]]].
  rewrite Hclen, Hfst in Hrun.
  rewrite Hclen in Hp. rewrite Hclen in Hsteps.
  exists st'. repeat split.
  - exact Hrun.
  - exact Hf.
  - exact Hp.
  - exact Hs.
  - exact Hm.
  - exact Ho.
  - exact Hc.
  - exact Hsteps.
Qed.

Theorem body_single_return : forall (slots : list nat) (e : aexpr) (vs : list Z) (r : Z)
    (pre rest : list instr) (st : state) (below : list Z) (retpc : nat) (cs : list nat)
    (m0 : nat -> Z) (out0 : list Z),
  length slots = length vs ->
  (forall s, In s slots -> (s < 4096)%nat) ->
  st_fail st = None ->
  st_pc st = length pre ->
  st_stack st = rev vs ++ below ->
  st_calls st = retpc :: cs ->
  st_mem st = m0 ->
  st_out st = out0 ->
  (length below + asize e <= stack_max)%nat ->
  eval_aexpr (prologue_mem slots vs m0) e r ->
  exists st',
    run (length slots + length (compile e) + 1)
        (pre ++ prologue slots ++ compile e ++ [RET] ++ rest) st = st'
    /\ st_fail st' = None
    /\ st_pc st' = retpc
    /\ st_stack st' = r :: below
    /\ st_calls st' = cs
    /\ st_mem st' = prologue_mem slots vs m0
    /\ st_out st' = out0
    /\ st_steps st' = (st_steps st + length slots + length (compile e) + 1)%nat.
Proof.
  intros slots e vs r pre rest st below retpc cs m0 out0
         Hlen Hrange Hfail Hpc Hstk Hcalls Hmem Hout Hbound Heval.
  (* 1. Prologue: pop the arguments into their slots. *)
  destruct (prologue_correct slots vs m0 below pre (compile e ++ [RET] ++ rest) st
              Hlen Hrange Hfail Hpc Hstk Hmem)
    as [st1 [Hr1 [Hf1 [Hp1 [Hs1 [Hm1 [Ho1 [Hc1 Hsteps1]]]]]]]].
  (* 2. Body expression: push the return value. *)
  assert (Hplen : length (prologue slots) = length slots).
  { unfold prologue. rewrite map_length, rev_length. reflexivity. }
  assert (Hmem1 : prologue_mem slots vs m0 = st_mem st1) by (rewrite Hm1; reflexivity).
  assert (Hpc1 : st_pc st1 = length (pre ++ prologue slots)).
  { rewrite Hp1, app_length, Hplen. lia. }
  assert (Hbound1 : (length (st_stack st1) + asize e <= stack_max)%nat).
  { rewrite Hs1. exact Hbound. }
  destruct (compile_correct (prologue_mem slots vs m0) e r Heval
              (pre ++ prologue slots) ([RET] ++ rest) st1
              Hmem1 Hf1 Hpc1 Hbound1)
    as [st2 [Hr2 [Hf2 [Hp2 [Hs2 [Hm2 [Ho2 [Hc2 Hsteps2]]]]]]]].
  assert (Hr2' : run (length (compile e))
                   (pre ++ prologue slots ++ compile e ++ [RET] ++ rest) st1 = st2).
  { rewrite <- (app_assoc pre (prologue slots) (compile e ++ [RET] ++ rest)) in Hr2.
    exact Hr2. }
  (* 3. RET: pop the return address and jump. *)
  assert (Hnth : nth_error (pre ++ prologue slots ++ compile e ++ [RET] ++ rest)
                           (st_pc st2) = Some RET).
  { rewrite Hp2. rewrite <- app_length.
    rewrite (app_assoc pre (prologue slots) (compile e ++ [RET] ++ rest)).
    rewrite (app_assoc (pre ++ prologue slots) (compile e) ([RET] ++ rest)).
    apply nth_error_pre_single. }
  assert (Hc2' : st_calls st2 = retpc :: cs) by (rewrite Hc2, Hc1; exact Hcalls).
  assert (Hret : run 1 (pre ++ prologue slots ++ compile e ++ [RET] ++ rest) st2 =
    mkState retpc (r :: below) cs (st_mem st2) out0 ((st_steps st2 + 1)%nat) None).
  { rewrite (ret_returns _ _ _ _ Hf2 Hnth Hc2'). rewrite Hs2, Hs1, Ho2, Ho1, Hout. reflexivity. }
  exists (mkState retpc (r :: below) cs (st_mem st2) out0 ((st_steps st2 + 1)%nat) None).
  repeat split.
  - assert (Hfuel : (length slots + length (compile e) + 1)%nat
                    = (length slots + (length (compile e) + 1))%nat) by lia.
    rewrite Hfuel, run_add, Hr1, run_add, Hr2'.
    exact Hret.
  - rewrite Hm2, Hm1. reflexivity.
  - rewrite st_steps_mkState, Hsteps2, Hsteps1. lia.
Qed.

(* The generalized call theorem: the callee's memory effect is
   carried as a function [f] instead of demanded to be the
   identity. [call_correct] is the instance [f := fun m => m];
   [call_single_return] discharges the hypothesis for
   single-return bodies with [f := prologue_mem slots vs]. *)

Theorem call_correct_mem : forall (args : list aexpr) (vs : list Z)
    (pre post callee_code : list instr) (st : state) (r : Z)
    (fuel_callee : nat) (f : (nat -> Z) -> (nat -> Z)),
  eval_aexpr_list (st_mem st) args vs ->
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
       /\ st_mem st_ret = f (st_mem st)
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
    /\ st_mem st' = f (st_mem st)
    /\ st_out st' = st_out st
    /\ st_calls st' = st_calls st.
Proof.
  intros args vs pre post callee_code st r fuel_callee f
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
  { destruct (compile_list_correct (st_mem st) args vs Heval pre
                ([CALL t] ++ post ++ callee_code) st
                eq_refl Hfail Hpc Hlen)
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

(* COQ-006, step 2 discharge for single-return bodies: a call
   to a compiled single-return body runs to the return pc with
   the return value on the stack, the call stack restored, and
   memory equal to the prologue effect on the caller memory. *)

Theorem call_single_return : forall (slots : list nat) (e : aexpr) (vs : list Z)
    (args : list aexpr) (r : Z) (pre post : list instr) (st : state),
  length slots = length vs ->
  (forall s, In s slots -> (s < 4096)%nat) ->
  eval_aexpr_list (st_mem st) args vs ->
  st_fail st = None ->
  st_pc st = length pre ->
  (length (st_stack st) + asize_list args <= stack_max)%nat ->
  (length (st_stack st) + asize e <= stack_max)%nat ->
  (length (st_calls st) < call_max)%nat ->
  eval_aexpr (prologue_mem slots vs (st_mem st)) e r ->
  exists st',
    run (length (compile_list args) + 1 + (length slots + length (compile e) + 1))
        (pre ++ compile_list args ++
         [CALL (Z.of_nat (length pre + length (compile_list args) + 1 + length post))] ++
         post ++ (prologue slots ++ compile e ++ [RET]))
        st = st'
    /\ st_fail st' = None
    /\ st_pc st' = (length pre + length (compile_list args) + 1)%nat
    /\ st_stack st' = r :: st_stack st
    /\ st_mem st' = prologue_mem slots vs (st_mem st)
    /\ st_out st' = st_out st
    /\ st_calls st' = st_calls st.
Proof.
  intros slots e vs args r pre post st Hlen Hrange Heval Hfail Hpc HlenA HlenE Hcalls HevalE.
  assert (Hcode : (0 < length (prologue slots ++ compile e ++ [RET]))%nat).
  { rewrite !app_length. simpl. lia. }
  apply (call_correct_mem args vs pre post (prologue slots ++ compile e ++ [RET]) st r
           (length slots + length (compile e) + 1) (prologue_mem slots vs)).
  - exact Heval.
  - exact Hfail.
  - exact Hpc.
  - exact HlenA.
  - exact Hcalls.
  - exact Hcode.
  - intros st_entry HfE HpE HsE HcE HmE HoE.
    assert (HP : (pre ++ compile_list args ++
                  [CALL (Z.of_nat (length pre + length (compile_list args) + 1 + length post))] ++
                  post ++ (prologue slots ++ compile e ++ [RET]))
               = ((pre ++ compile_list args ++
                   [CALL (Z.of_nat (length pre + length (compile_list args) + 1 + length post))] ++
                   post) ++ prologue slots ++ compile e ++ [RET] ++ [])).
    { rewrite !app_assoc. rewrite app_nil_r. reflexivity. }
    assert (HpE' : st_pc st_entry =
      length (pre ++ compile_list args ++
              [CALL (Z.of_nat (length pre + length (compile_list args) + 1 + length post))] ++
              post)).
    { rewrite HpE. rewrite !app_length. simpl. lia. }
    rewrite HP.
    destruct (body_single_return slots e vs r
                (pre ++ compile_list args ++
                 [CALL (Z.of_nat (length pre + length (compile_list args) + 1 + length post))] ++
                 post)
                [] st_entry (st_stack st)
                (length pre + length (compile_list args) + 1)%nat (st_calls st)
                (st_mem st) (st_out st)
                Hlen Hrange HfE HpE' HsE HcE HmE HoE HlenE HevalE)
      as [st_ret [Hrun [Hf [Hp [Hs [Hc [Hm [Ho Hsteps]]]]]]]].
    exists st_ret. repeat split.
    + exact Hrun.
    + exact Hf.
    + exact Hp.
    + exact Hs.
    + exact Hc.
    + exact Hm.
    + exact Ho.
Qed.

(* --- Step 3a: statement compiler (print-free bodies) --- *)
(* The statement layer compiles TypedIR [stmt] whose expressions lie
   in the [aexpr] subset. [SPrint] is NOT compiled here: it changes
   [st_out], so the mem-only call theorem does not cover it. Step 3b
   extends [compile_stmt] with print and generalizes the call
   theorem to carry the output effect. The scope is recorded, not
   hidden: bodies with calls, arrays, or prints do not compile
   ([compile_stmts] returns [None]) and the correctness theorem is
   vacuous for them. *)

Fixpoint expr_to_aexpr (e : expr) : option aexpr :=
  match e with
  | EInt n => Some (AInt n)
  | EVar s => Some (AVar s)
  | ENeg e' => match expr_to_aexpr e' with
               | Some a => Some (ANeg a)
               | None => None
               end
  | EBin op a' b' =>
      match expr_to_aexpr a', expr_to_aexpr b' with
      | Some a, Some b => Some (ABin op a b)
      | _, _ => None
      end
  | _ => None
  end.

(* Computable evaluator for [aexpr]. [None] means the evaluation
   does not produce an int64 (out-of-range literal, unbound slot
   index, neg/div overflow, division by zero). It is the function
   the statement memory effect is computed with; soundness and
   completeness below tie it to [eval_aexpr]. *)
Fixpoint eval_aexpr_fun (mem : nat -> Z) (a : aexpr) : option Z :=
  match a with
  | AInt n => if in_int64_b n then Some n else None
  | AVar s => if Nat.ltb s 4096 then Some (mem s) else None
  | ANeg a' => match eval_aexpr_fun mem a' with
               | Some x => checked_neg x
               | None => None
               end
  | ABin op a' b' =>
      match eval_aexpr_fun mem a', eval_aexpr_fun mem b' with
      | Some x, Some y => binop_eval op x y
      | _, _ => None
      end
  end.

Lemma eval_aexpr_fun_sound : forall mem a v,
  eval_aexpr_fun mem a = Some v -> eval_aexpr mem a v.
Proof.
  intros mem a. induction a as [n | s | a' IH | op a' IH1 b' IH2]; intros v H.
  - simpl in H. destruct (in_int64_b n) eqn:E; [| discriminate].
    injection H as H. subst v. apply EA_Int.
    apply in_int64_b_correct. exact E.
  - simpl in H. destruct (Nat.ltb s 4096) eqn:E; [| discriminate].
    injection H as H. subst v. apply EA_Var.
    apply Nat.ltb_lt. exact E.
  - simpl in H. destruct (eval_aexpr_fun mem a') as [x |] eqn:E; [| discriminate].
    eapply EA_Neg; [apply IH; reflexivity | exact H].
  - simpl in H. destruct (eval_aexpr_fun mem a') as [x |] eqn:E1; [| discriminate].
    destruct (eval_aexpr_fun mem b') as [y |] eqn:E2; [| discriminate].
    eapply EA_Bin; [apply IH1; reflexivity | apply IH2; reflexivity | exact H].
Qed.

Lemma eval_aexpr_fun_complete : forall mem a v,
  eval_aexpr mem a v -> eval_aexpr_fun mem a = Some v.
Proof.
  intros mem a v H.
  induction H as [mem n Hin | mem s Hs | mem a x v He IH Heq
                  | mem op a b x y v He1 IH1 He2 IH2 Heq].
  - simpl. rewrite (proj2 (in_int64_b_correct n) Hin). reflexivity.
  - simpl. rewrite (proj2 (Nat.ltb_lt s 4096) Hs). reflexivity.
  - simpl. rewrite IH. exact Heq.
  - simpl. rewrite IH1, IH2. exact Heq.
Qed.

(* The environment/memory correspondence: every bound slot holds
   exactly the int in memory at that slot; unbound slots hold
   nothing (never an array). The prologue establishes it for the
   parameters; each let/assign preserves it. *)
Definition env_mem_agree (env : venv) (m : nat -> Z) : Prop :=
  forall s, env s = Some (VInt (m s)) \/ env s = None.

Lemma agree_update : forall env m x v,
  env_mem_agree env m ->
  env_mem_agree (update env x (VInt v)) (mem_update m x v).
Proof.
  intros env m x v Hagree s.
  destruct (Nat.eq_dec s x) as [E | E].
  - subst s. left. unfold update, mem_update.
    destruct (Nat.eq_dec x x) as [_ | C]; [reflexivity | congruence].
  - unfold update, mem_update.
    destruct (Nat.eq_dec s x) as [C | _]; [congruence | exact (Hagree s)].
Qed.

(* Inversion lemmas for the [aexpr]-subset Scheme evaluation, so the
   correspondence proof below never depends on inversion's
   auto-generated hypothesis names. *)
Lemma eval_expr_int_inv : forall env fenv n v,
  eval_expr env fenv (EInt n) v -> v = VInt n /\ in_int64 n.
Proof.
  intros env fenv n v H. inversion H. subst.
  split; [reflexivity | assumption].
Qed.

Lemma eval_expr_var_inv : forall env fenv x v,
  eval_expr env fenv (EVar x) v -> env x = Some v.
Proof.
  intros env fenv x v H. inversion H. subst. assumption.
Qed.

Lemma eval_expr_neg_inv : forall env fenv e v,
  eval_expr env fenv (ENeg e) v ->
  exists a v', v = VInt v' /\ eval_expr env fenv e (VInt a)
               /\ checked_neg a = Some v'.
Proof.
  intros env fenv e v H. inversion H. subst.
  eexists. eexists. repeat split; eauto.
Qed.

Lemma eval_expr_bin_inv : forall env fenv op a b v,
  eval_expr env fenv (EBin op a b) v ->
  exists va vb v', v = VInt v' /\ eval_expr env fenv a (VInt va)
                   /\ eval_expr env fenv b (VInt vb)
                   /\ binop_eval op va vb = Some v'.
Proof.
  intros env fenv op a b v H. inversion H. subst.
  eexists. eexists. eexists. repeat split; eauto.
Qed.

(* Scheme evaluation of an [aexpr]-translatable expression yields
   an int, and that int is the [eval_aexpr] value in the
   corresponding memory. Proved by induction on the expression
   (not on the derivation: [eval_expr] is mutually inductive). *)
Lemma eval_expr_aexpr_val : forall env fenv mem e v a,
  expr_to_aexpr e = Some a ->
  env_mem_agree env mem ->
  (forall s, In s (aexpr_vars a) -> (s < 4096)%nat) ->
  eval_expr env fenv e v ->
  exists v', v = VInt v' /\ eval_aexpr mem a v'.
Proof.
  intros env fenv mem e.
  induction e as [n | s | e' IH | op a' IHa b' IHb
                  | es IHes | a' IHa i' IHi | e' IH | e' IH | f args IHargs];
    intros v a Htr Hagree Hrange Heval.
  - (* EInt *)
    simpl in Htr. injection Htr as Htr. subst a.
    destruct (eval_expr_int_inv _ _ _ _ Heval) as [Hv Hin].
    subst v. exists n. split; [reflexivity | ].
    apply EA_Int. exact Hin.
  - (* EVar *)
    simpl in Htr. injection Htr as Htr. subst a.
    pose proof (eval_expr_var_inv _ _ _ _ Heval) as Henv.
    destruct (Hagree s) as [Hag | Hag].
    + rewrite Hag in Henv. injection Henv as Henv. subst v.
      exists (mem s). split; [reflexivity | apply EA_Var].
      apply Hrange. simpl. left. reflexivity.
    + congruence.
  - (* ENeg *)
    simpl in Htr. destruct (expr_to_aexpr e') as [a0 |] eqn:Etr; [| discriminate].
    injection Htr as Htr. subst a.
    destruct (eval_expr_neg_inv _ _ _ _ Heval) as [a1 [v0 [Hv [Hev1 Hneg]]]].
    subst v.
    destruct (IH (VInt a1) a0 eq_refl Hagree Hrange Hev1) as [v' [Hv' Hev']].
    injection Hv' as Hv'. subst a1.
    exists v0. split; [reflexivity | ].
    eapply EA_Neg; [exact Hev' | exact Hneg].
  - (* EBin *)
    simpl in Htr.
    destruct (expr_to_aexpr a') as [a0 |] eqn:Etr1; [| discriminate].
    destruct (expr_to_aexpr b') as [b0 |] eqn:Etr2; [| discriminate].
    injection Htr as Htr. subst a.
    destruct (eval_expr_bin_inv _ _ _ _ _ _ Heval)
      as [va [vb [v0 [Hv [Heva [Hevb Hop]]]]]].
    subst v.
    assert (Hrange1 : forall s0, In s0 (aexpr_vars a0) -> (s0 < 4096)%nat).
    { intros s0 Hin. apply Hrange. simpl. apply in_or_app. left. exact Hin. }
    assert (Hrange2 : forall s0, In s0 (aexpr_vars b0) -> (s0 < 4096)%nat).
    { intros s0 Hin. apply Hrange. simpl. apply in_or_app. right. exact Hin. }
    destruct (IHa (VInt va) a0 eq_refl Hagree Hrange1 Heva) as [va' [Hva Heva']].
    destruct (IHb (VInt vb) b0 eq_refl Hagree Hrange2 Hevb) as [vb' [Hvb Hevb']].
    injection Hva as Hva. injection Hvb as Hvb. subst va vb.
    exists v0. split; [reflexivity | ].
    eapply EA_Bin; [exact Heva' | exact Hevb' | exact Hop].
  - simpl in Htr. discriminate.
  - simpl in Htr. discriminate.
  - simpl in Htr. discriminate.
  - simpl in Htr. discriminate.
  - simpl in Htr. discriminate.
Qed.

Definition stmt_expr (s : stmt) : expr :=
  match s with
  | SLet _ e => e
  | SAssign _ e => e
  | SPrint e => e
  | SReturn e => e
  end.

Definition compile_stmt (s : stmt) : option (list instr) :=
  match s with
  | SLet x e => match expr_to_aexpr e with
                | Some a => Some (compile a ++ [STO (Z.of_nat x)])
                | None => None
                end
  | SAssign x e => match expr_to_aexpr e with
                   | Some a => Some (compile a ++ [STO (Z.of_nat x)])
                   | None => None
                   end
  | SPrint _ => None
  | SReturn e => match expr_to_aexpr e with
                 | Some a => Some (compile a ++ [RET])
                 | None => None
                 end
  end.

Fixpoint compile_stmts (body : list stmt) : option (list instr) :=
  match body with
  | [] => Some []
  | s :: rest => match compile_stmt s, compile_stmts rest with
                 | Some c1, Some c2 => Some (c1 ++ c2)
                 | _, _ => None
                 end
  end.

(* The memory effect of a statement body, as a function of the
   entry memory. A let/assign stores the computably evaluated
   value; a return stops the body (later statements are dead);
   a print does not touch memory. The [None] branches are dead
   whenever the body has a Scheme derivation (then every
   expression translates and evaluates); the correctness theorem
   rules them out there, it does not hide them. *)
Fixpoint stmt_effect (body : list stmt) (m : nat -> Z) : nat -> Z :=
  match body with
  | [] => m
  | SLet x e :: rest =>
      match expr_to_aexpr e with
      | Some a => match eval_aexpr_fun m a with
                  | Some v => stmt_effect rest (mem_update m x v)
                  | None => m
                  end
      | None => m
      end
  | SAssign x e :: rest =>
      match expr_to_aexpr e with
      | Some a => match eval_aexpr_fun m a with
                  | Some v => stmt_effect rest (mem_update m x v)
                  | None => m
                  end
      | None => m
      end
  | SPrint _ :: rest => stmt_effect rest m
  | SReturn _ :: _ => m
  end.

(* --- Step 3a support: the prologue memory effect, per slot --- *)
(* [prologue_mem] folds over [combine (rev slots) (rev vs)]; the
   lemmas below read it slot-by-slot, which is what the callee
   environment/memory agreement needs. [store_params] is the same
   fold in forward order (the head update applied last, matching
   the reversed fold); order does not matter per slot because each
   slot is updated once (NoDup) and the first occurrence wins. *)

Lemma combine_snoc : forall (l1 : list nat) (l2 : list Z) (x : nat) (y : Z),
  length l1 = length l2 ->
  combine (l1 ++ [x]) (l2 ++ [y]) = combine l1 l2 ++ [(x, y)].
Proof.
  induction l1 as [| a l1 IH]; intros l2 x y Hlen.
  - destruct l2 as [| b l2]; [reflexivity | simpl in Hlen; discriminate].
  - destruct l2 as [| b l2]; [simpl in Hlen; discriminate | ].
    simpl. rewrite IH; [reflexivity | simpl in Hlen; lia].
Qed.

Lemma store_list_snoc : forall pairs m p,
  store_list (pairs ++ [p]) m = mem_update (store_list pairs m) (fst p) (snd p).
Proof.
  induction pairs as [| q pairs IH]; intros m p.
  - destruct p as [s v]. reflexivity.
  - destruct q as [s0 v0]. simpl. rewrite IH. reflexivity.
Qed.

Fixpoint store_params (slots : list nat) (vs : list Z) (m : nat -> Z) : nat -> Z :=
  match slots, vs with
  | s :: ss, v :: vs' => mem_update (store_params ss vs' m) s v
  | _, _ => m
  end.

Lemma prologue_mem_cons : forall s ss v vs' m,
  length ss = length vs' ->
  prologue_mem (s :: ss) (v :: vs') m = mem_update (prologue_mem ss vs' m) s v.
Proof.
  intros s ss v vs' m Hlen. unfold prologue_mem.
  cbn [rev].
  rewrite combine_snoc by (rewrite !rev_length; exact Hlen).
  rewrite store_list_snoc. reflexivity.
Qed.

Lemma prologue_mem_eq : forall slots vs m,
  length slots = length vs ->
  prologue_mem slots vs m = store_params slots vs m.
Proof.
  induction slots as [| s ss IH]; intros vs m Hlen.
  - destruct vs as [| v vs']; [reflexivity | simpl in Hlen; discriminate].
  - destruct vs as [| v vs']; [simpl in Hlen; discriminate | ].
    rewrite prologue_mem_cons by (simpl in Hlen; lia).
    rewrite IH by (simpl in Hlen; lia).
    reflexivity.
Qed.

Lemma store_params_lookup : forall slots vs m s w,
  NoDup slots -> length slots = length vs ->
  In (s, w) (combine slots vs) ->
  store_params slots vs m s = w.
Proof.
  induction slots as [| x ss IH]; intros vs m s w Hnd Hlen Hin.
  - destruct vs as [| v vs']; [simpl in Hin; destruct Hin | simpl in Hlen; discriminate].
  - destruct vs as [| v vs']; [simpl in Hlen; discriminate | ].
    simpl in Hin. destruct Hin as [Heq | Hin].
    + injection Heq as Heq1 Heq2. subst x. subst v.
      simpl. unfold mem_update.
      destruct (Nat.eq_dec s s) as [_ | C]; [reflexivity | congruence].
    + assert (Hne : s <> x).
      { intros E. subst s. inversion Hnd. subst.
        apply H1. apply (in_combine_l ss vs' x w). exact Hin. }
      simpl. unfold mem_update.
      destruct (Nat.eq_dec s x) as [C | _]; [congruence | ].
      apply IH; [inversion Hnd; subst; assumption | simpl in Hlen; lia | exact Hin].
Qed.

Lemma in_combine_exists : forall {A B : Type} (l1 : list A) (l2 : list B) (s : A),
  In s l1 -> length l1 = length l2 ->
  exists w, In (s, w) (combine l1 l2).
Proof.
  induction l1 as [| x l1 IH]; intros l2 s Hin Hlen.
  - destruct Hin.
  - destruct l2 as [| y l2]; [simpl in Hlen; discriminate | ].
    simpl in Hin. destruct Hin as [Heq | Hin].
    + subst x. exists y. left. reflexivity.
    + assert (Hlen' : length l1 = length l2) by (simpl in Hlen; lia).
      destruct (IH l2 s Hin Hlen') as [w Hw].
      exists w. right. exact Hw.
Qed.

Lemma in_combine_map : forall (l1 : list nat) (l2 : list Z) (s : nat) (w : Z),
  In (s, VInt w) (combine l1 (map VInt l2)) -> In (s, w) (combine l1 l2).
Proof.
  induction l1 as [| x l1 IH]; intros l2 s w Hin.
  - destruct Hin.
  - destruct l2 as [| y l2]; [simpl in Hin; destruct Hin | ].
    simpl in Hin. destruct Hin as [Heq | Hin].
    + injection Heq as Heq1 Heq2. subst x. subst y.
      left. reflexivity.
    + right. apply IH. exact Hin.
Qed.

Lemma prologue_mem_param : forall slots vs m s w,
  NoDup slots -> length slots = length vs ->
  In (s, w) (combine slots vs) ->
  prologue_mem slots vs m s = w.
Proof.
  intros slots vs m s w Hnd Hlen Hin.
  rewrite prologue_mem_eq by exact Hlen.
  apply store_params_lookup; assumption.
Qed.

(* The callee's initial Scheme environment (parameters bound to
   the argument ints) agrees with the post-prologue memory: each
   parameter slot holds its argument, every other slot is unbound.
   Requires distinct parameter slots (NoDup); duplicate parameter
   names would share a slot in the ML lowering and are excluded
   by that hypothesis. *)
Lemma prologue_agree : forall slots vs m,
  NoDup slots -> length slots = length vs ->
  env_mem_agree (bind_params slots (map VInt vs) empty_venv)
                (prologue_mem slots vs m).
Proof.
  intros slots vs m Hnd Hlen s.
  destruct (in_dec Nat.eq_dec s slots) as [Hin | Hnin].
  - assert (HlenV : length slots = length (map VInt vs))
      by (rewrite map_length; exact Hlen).
    destruct (in_combine_exists slots (map VInt vs) s Hin HlenV) as [wv Hwv].
    destruct wv as [w | arr].
    + left.
      assert (Hbp : bind_params slots (map VInt vs) empty_venv s = Some (VInt w)).
      { apply bind_params_in; [exact Hnd | exact HlenV | exact Hwv]. }
      rewrite Hbp. f_equal. f_equal. symmetry.
      apply prologue_mem_param; [exact Hnd | exact Hlen | ].
      apply in_combine_map. exact Hwv.
    + exfalso.
      apply (in_combine_r slots (map VInt vs) s (VArr arr)) in Hwv.
      apply in_map_iff in Hwv. destruct Hwv as [w [Heq _]]. discriminate.
  - right. rewrite bind_params_not_in by exact Hnin. reflexivity.
Qed.
