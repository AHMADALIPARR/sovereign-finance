(* Phase 11.B — Coq: typed intermediate representation. *)
(* SPDX-License-Identifier: AGPL-3.0-only *)
(*
   The source language as Coq data: types, the expression and
   statement AST, function definitions, and programs. Variables and
   function names are natural numbers (a naming map connects them
   to the source names; the ML and Scheme sides use strings).
   The type checker is a function (option ty), so it is
   deterministic by construction; the empty array literal is typed
   TArr TInt, matching ml/types.ml.
   Restriction, recorded honestly: the Coq checker requires
   functions to be defined before use (it checks them in definition
   order, accumulating signatures). The ML checker is more
   permissive (topological order over the call graph, so forward
   references are accepted). The Coq checker therefore accepts a
   subset of what the ML checker accepts; it never accepts an
   ill-typed program. See PH11B-COQ-003.
*)

From Coq Require Import ZArith List Bool Lia.
Require Import Phase11B.MachineState.
Import ListNotations.
Open Scope Z_scope.

Inductive ty : Type :=
  | TInt : ty
  | TBool : ty
  | TArr : ty -> ty
  (* A function type records its ARITY (a nat), not the list of
     parameter types: in the admitted subset every parameter is
     TInt, so the list would always be [TInt; ...; TInt] and the
     arity carries the same information. This keeps [ty] free of
     a [list ty] argument, which [Scheme Equality] rejects.
     The ML layer records the full list (always all-TInt);
     [TFn n r] here is [TFn (repeat TInt n) r] there. *)
  | TFn : nat -> ty -> ty.

Scheme Equality for ty.

Inductive binop : Type :=
  | BAdd | BSub | BMul | BDiv | BMod
  | BEq | BNe | BLt | BLe | BGt | BGe.

Definition is_arith (op : binop) : bool :=
  match op with
  | BAdd | BSub | BMul | BDiv | BMod => true
  | _ => false
  end.

Definition is_cmp (op : binop) : bool :=
  match op with
  | BEq | BNe | BLt | BLe | BGt | BGe => true
  | _ => false
  end.

Inductive expr : Type :=
  | EInt : Z -> expr
  | EVar : nat -> expr
  | ENeg : expr -> expr
  | EBin : binop -> expr -> expr -> expr
  | EArr : list expr -> expr
  | EIndex : expr -> expr -> expr
  | ELen : expr -> expr
  | ESum : expr -> expr
  | ECall : nat -> list expr -> expr.

Inductive stmt : Type :=
  | SLet : nat -> expr -> stmt
  | SAssign : nat -> expr -> stmt
  | SPrint : expr -> stmt
  | SReturn : expr -> stmt.

Record fn_def : Type := mkFn {
  fn_name : nat;
  fn_params : list nat;
  fn_body : list stmt
}.

Record program : Type := mkProg {
  prog_fns : list fn_def;
  prog_stmts : list stmt
}.

Definition tenv := list (nat * ty).

Fixpoint lookup (env : tenv) (x : nat) : option ty :=
  match env with
  | [] => None
  | (y, t) :: rest => if Nat.eq_dec x y then Some t else lookup rest x
  end.

(* --- expression checker --- *)

Fixpoint typecheck (env : tenv) (e : expr) : option ty :=
  match e with
  | EInt n => if in_int64_b n then Some TInt else None
  | EVar x => lookup env x
  | ENeg e1 =>
      match typecheck env e1 with
      | Some TInt => Some TInt
      | _ => None
      end
  | EBin op a b =>
      match typecheck env a, typecheck env b with
      | Some TInt, Some TInt =>
          if is_arith op then Some TInt
          else if is_cmp op then Some TBool
          else None
      | _, _ => None
      end
  | EArr [] => Some (TArr TInt)
  | EArr (first :: rest) =>
      match typecheck env first with
      | None => None
      | Some t =>
          if forallb (fun e => match typecheck env e with
                               | Some t' => if ty_eq_dec t t' then true else false
                               | None => false
                               end) rest
          then Some (TArr t)
          else None
      end
  | EIndex a i =>
      match typecheck env a, typecheck env i with
      | Some (TArr t), Some TInt => Some t
      | _, _ => None
      end
  | ELen e1 =>
      match typecheck env e1 with
      | Some (TArr _) => Some TInt
      | _ => None
      end
  | ESum e1 =>
      match typecheck env e1 with
      | Some (TArr TInt) => Some TInt
      | _ => None
      end
  | ECall f args =>
      match lookup env f with
      | Some (TFn arity ret) =>
          if Nat.eqb (length args) arity then
            (* Every parameter is TInt in the admitted subset, so
               each argument must check as TInt. *)
            let checks :=
              map (fun e => match typecheck env e with
                            | Some TInt => true
                            | _ => false
                            end) args
            in
            if forallb (fun b => b) checks then Some ret else None
          else None
      | _ => None
      end
  end.

(* --- statement checker ---
   Threads the environment and the return type seen so far. A
   second Return of a different type is a type error. *)

Fixpoint typecheck_stmts (env : tenv) (ret : option ty) (ss : list stmt)
  : option (tenv * option ty) :=
  match ss with
  | [] => Some (env, ret)
  | SLet x e :: rest =>
      match typecheck env e with
      | Some t => typecheck_stmts ((x, t) :: env) ret rest
      | None => None
      end
  | SAssign x e :: rest =>
      match lookup env x, typecheck env e with
      | Some t, Some t' =>
          if ty_eq_dec t t' then typecheck_stmts env ret rest else None
      | _, _ => None
      end
  | SPrint e :: rest =>
      match typecheck env e with
      | Some _ => typecheck_stmts env ret rest
      | None => None
      end
  | SReturn e :: rest =>
      match typecheck env e with
      | Some t =>
          match ret with
          | None => typecheck_stmts env (Some t) rest
          | Some t' =>
              if ty_eq_dec t t' then typecheck_stmts env ret rest else None
          end
      | None => None
      end
  end.

(* --- function and program checker --- *)

(* Check one function body. Parameters are int64 (the v2 calling
   convention carries only int64 values in slots). Returns the
   function's type, or None. The body must end with a return. *)
Definition typecheck_fn (genv : tenv) (f : fn_def) : option ty :=
  let local :=
    fold_left (fun e p => (p, TInt) :: e) (fn_params f) genv
  in
  match typecheck_stmts local None (fn_body f) with
  | Some (_, Some ret) => Some (TFn (length (fn_params f)) ret)
  | _ => None
  end.

(* Check a program in definition order (see the header note). *)
Fixpoint typecheck_fns (genv : tenv) (fns : list fn_def)
  : option tenv :=
  match fns with
  | [] => Some genv
  | f :: rest =>
      match typecheck_fn genv f with
      | Some (TFn arity ret) =>
          typecheck_fns ((fn_name f, TFn arity ret) :: genv) rest
      | _ => None
      end
  end.

Definition typecheck_prog (p : program) : bool :=
  match typecheck_fns [] (prog_fns p) with
  | None => false
  | Some genv =>
      match typecheck_stmts genv None (prog_stmts p) with
      | Some _ => true
      | None => false
      end
  end.

(* --- basic lemmas (all by computation) --- *)

Lemma typecheck_int : forall env n,
  typecheck env (EInt n) = (if in_int64_b n then Some TInt else None).
Proof. intros env n. reflexivity. Qed.

Lemma typecheck_var : forall env x,
  typecheck env (EVar x) = lookup env x.
Proof. intros env x. reflexivity. Qed.

Lemma typecheck_neg_int : forall env e,
  typecheck env e = Some TInt ->
  typecheck env (ENeg e) = Some TInt.
Proof.
  intros env e H. simpl. rewrite H. reflexivity.
Qed.

Lemma typecheck_neg_not_int : forall env e,
  typecheck env e <> Some TInt ->
  typecheck env (ENeg e) = None.
Proof.
  intros env e H. simpl.
  destruct (typecheck env e) as [t |] eqn:E.
  - destruct t; try reflexivity. exfalso. apply H. reflexivity.
  - reflexivity.
Qed.
