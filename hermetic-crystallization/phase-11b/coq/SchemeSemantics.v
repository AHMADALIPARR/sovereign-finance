(* Phase 11.B — Coq: Scheme reference semantics (big-step). *)
(* SPDX-License-Identifier: AGPL-3.0-only *)
(*
   The Scheme reference evaluator as big-step inductive relations,
   mirroring scheme/evaluator.scm. Evaluation is left-to-right and
   call-by-value; comparisons return 1/0, exactly as the P-machine
   does; arrays are lists with bounds checks; the sum accumulates
   left-to-right with checked addition (so an intermediate overflow
   fails exactly where the P-machine's sum loop fails).
   Function calls (ECall) have NO rule in eval_expr: the relation
   is undefined on them, and eval_expr_no_call states that
   precisely. The call semantics is an open obligation
   (PH11B-COQ-004), not a silently assumed rule. The compiler
   correctness theorem (CompilerCorrectness.v) is proved for the
   arithmetic-expression subset, which is fully covered here; its
   determinism is proved there for that subset. Determinism of the
   FULL relation is an open obligation (PH11B-COQ-005): it needs a
   mutual induction over eval_expr/eval_list, which is not
   attempted in an unchecked file.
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
with eval_list : venv -> fenv -> list expr -> list Z -> Prop :=
  | Ev_Nil : forall env fenv,
      eval_list env fenv [] []
  | Ev_Cons : forall env fenv e es v vs,
      eval_expr env fenv e (VInt v) ->
      eval_list env fenv es vs ->
      eval_list env fenv (e :: es) (v :: vs).

(* Statement blocks. The result triple is (return value, final
   environment, final output): None means the block completed
   normally; Some v means it returned v. A Return exits the block
   immediately (the rest is not evaluated). *)
Inductive eval_stmts : venv -> fenv -> list stmt -> list Z ->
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

(* Function calls have no evaluation rule: the relation is
   undefined on them. This is a precise statement of the current
   scope, not a silent assumption. *)
Lemma eval_expr_no_call : forall env fenv f args v,
  ~ eval_expr env fenv (ECall f args) v.
Proof.
  intros env fenv f args v H. inversion H.
Qed.
