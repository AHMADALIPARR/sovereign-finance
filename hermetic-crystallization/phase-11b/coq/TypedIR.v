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
   Topological order (PH11B-COQ-003, discharged): [typecheck_prog_topo]
   checks functions in Kahn topological order over the call graph,
   so forward references are accepted, matching ml/types.ml. The
   definition-order checker [typecheck_prog] remains as the
   conservative core. [topo_loop_sound] shows the picked order
   checks in that order; [topo_loop_complete] shows definition-order
   acceptance implies the loop succeeds; [witness_topo_accepts] is
   a concrete forward reference accepted by the topo checker and
   rejected by the definition-order checker. Boundary, stated
   openly: program-level def-order-to-topo acceptance equivalence
   (genv signature agreement across orders) is not proved here;
   the loop-level theorems above are the discharged content.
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

(* --- PH11B-COQ-003: topological-order checker --- *)

Fixpoint calls_of_expr (e : expr) : list nat :=
  match e with
  | EInt _ => []
  | EVar _ => []
  | ENeg e1 => calls_of_expr e1
  | EBin _ a b => calls_of_expr a ++ calls_of_expr b
  | EArr es => concat (map calls_of_expr es)
  | EIndex a i => calls_of_expr a ++ calls_of_expr i
  | ELen e1 => calls_of_expr e1
  | ESum e1 => calls_of_expr e1
  | ECall f args => f :: concat (map calls_of_expr args)
  end.

Definition calls_of_stmt (s : stmt) : list nat :=
  match s with
  | SLet _ e => calls_of_expr e
  | SAssign _ e => calls_of_expr e
  | SPrint e => calls_of_expr e
  | SReturn e => calls_of_expr e
  end.

Definition calls_of_fn (f : fn_def) : list nat :=
  concat (map calls_of_stmt (fn_body f)).

(* Names bound by SLet in a body. A call target that is let-bound
   resolves through the local environment, not through [done], so
   readiness must count it as satisfied: the checker itself
   (typecheck_fn) resolves it identically in either order. *)
Definition let_vars_of_stmt (s : stmt) : list nat :=
  match s with
  | SLet x _ => [x]
  | _ => []
  end.

Definition let_vars (f : fn_def) : list nat :=
  concat (map let_vars_of_stmt (fn_body f)).

(* A function is ready when every call target is either already
   checked (in [done]) or let-bound in its own body. *)
Definition ready (done : tenv) (f : fn_def) : bool :=
  forallb (fun g => match lookup done g with
                    | Some _ => true
                    | None => existsb (Nat.eqb g) (let_vars f)
                    end) (calls_of_fn f).

(* First ready function in list order, with the remainder. *)
Fixpoint find_ready (done : tenv) (todo : list fn_def)
  : option (fn_def * list fn_def) :=
  match todo with
  | [] => None
  | f :: rest =>
      if ready done f then Some (f, rest)
      else match find_ready done rest with
           | None => None
           | Some (g, rest') => Some (g, f :: rest')
           end
  end.

(* Kahn's algorithm, fuel = number of functions remaining.
   Returns the picked order and the final genv. *)
Fixpoint topo_loop (fuel : nat) (done : tenv) (todo : list fn_def)
  : option (tenv * list fn_def) :=
  match todo with
  | [] => Some (done, [])
  | _ =>
      match fuel with
      | O => None
      | S fuel' =>
          match find_ready done todo with
          | None => None
          | Some (f, rest) =>
              match typecheck_fn done f with
              | Some (TFn arity ret) =>
                  match topo_loop fuel' ((fn_name f, TFn arity ret) :: done) rest with
                  | Some (genv, ord) => Some (genv, f :: ord)
                  | None => None
                  end
              | _ => None
              end
          end
      end
  end.

Definition typecheck_prog_topo (p : program) : bool :=
  match topo_loop (length (prog_fns p)) [] (prog_fns p) with
  | None => false
  | Some (genv, ord) =>
      match typecheck_fns [] ord with
      | None => false
      | Some genv2 =>
          match typecheck_stmts genv2 None (prog_stmts p) with
          | Some _ => true
          | None => false
          end
      end
  end.

(* --- loop soundness: the picked order checks in that order --- *)

Lemma topo_loop_sound : forall fuel done todo genv ord,
  topo_loop fuel done todo = Some (genv, ord) ->
  typecheck_fns done ord = Some genv.
Proof.
  induction fuel as [| fuel IH]; intros done todo genv ord H.
  - destruct todo as [| f rest].
    + simpl in H. inversion H; subst. simpl. reflexivity.
    + simpl in H. discriminate.
  - simpl in H. destruct todo as [| f rest].
    + inversion H; subst. simpl. reflexivity.
    + destruct (find_ready done (f :: rest)) as [[g rest'] |] eqn:Efr.
      * destruct (typecheck_fn done g) as [t |] eqn:Echk.
        -- destruct t as [| | t0 | arity ret].
           ++ simpl in H. discriminate.
           ++ simpl in H. discriminate.
           ++ simpl in H. discriminate.
           ++ destruct (topo_loop fuel ((fn_name g, TFn arity ret) :: done) rest')
                as [[genv' ord'] |] eqn:Erec.
              ** inversion H; subst. simpl. rewrite Echk.
                 exact (IH ((fn_name g, TFn arity ret) :: done) rest' genv ord' Erec).
              ** discriminate.
        -- simpl in H. discriminate.
      * discriminate.
Qed.

(* --- forward-reference witness --- *)

(* f (name 0) calls g (name 1); g is defined AFTER f.
   Def-order rejects (g not yet in genv when f is checked);
   topo accepts (f is ready only after g is picked). *)
Definition witness_prog : program :=
  mkProg [ mkFn 0%nat [] [ SReturn (ECall 1%nat [EInt 1]) ];
           mkFn 1%nat [10%nat] [ SReturn (EVar 10%nat) ] ]
         [ SPrint (ECall 0%nat []) ].

Example witness_def_order_rejects : typecheck_prog witness_prog = false.
Proof. reflexivity. Qed.

Example witness_topo_accepts : typecheck_prog_topo witness_prog = true.
Proof. reflexivity. Qed.

(* --- calls lemma: every call in a checking body resolves --- *)

Fixpoint esize (e : expr) : nat :=
  match e with
  | EInt _ => 1
  | EVar _ => 1
  | ENeg e1 => S (esize e1)
  | EBin _ a b => S (esize a + esize b)
  | EArr es => S (list_sum (map esize es))
  | EIndex a i => S (esize a + esize i)
  | ELen e1 => S (esize e1)
  | ESum e1 => S (esize e1)
  | ECall _ args => S (list_sum (map esize args))
  end.

Lemma in_list_sum_le : forall x l, In x l -> (x <= list_sum l)%nat.
Proof.
  intros x l. induction l as [| y rest IH]; intros Hin.
  - contradiction.
  - simpl in Hin. simpl. destruct Hin as [Heq | Hin].
    + subst y. lia.
    + assert ((x <= list_sum rest)%nat) by (apply IH; exact Hin). lia.
Qed.

Lemma typecheck_calls_expr_aux : forall n e env,
  (esize e <= n)%nat ->
  typecheck env e <> None ->
  forall g, In g (calls_of_expr e) ->
  exists arity ret, lookup env g = Some (TFn arity ret).
Proof.
  induction n as [| n IHn]; intros e env Hsize Hne g Hg.
  - destruct e; simpl in Hsize; lia.
  - destruct e as [z | x | e1 | op a b | es | a i | e1 | e1 | f args];
      simpl in Hsize; simpl in Hg.
    + contradiction.
    + contradiction.
    + (* ENeg *)
      destruct (typecheck env e1) as [t |] eqn:E1.
      * destruct t as [| | t0 | a0 r0].
        -- apply (IHn e1); [lia | rewrite E1; discriminate | exact Hg].
        -- simpl in Hne. rewrite E1 in Hne. simpl in Hne. congruence.
        -- simpl in Hne. rewrite E1 in Hne. simpl in Hne. congruence.
        -- simpl in Hne. rewrite E1 in Hne. simpl in Hne. congruence.
      * simpl in Hne. rewrite E1 in Hne. simpl in Hne. congruence.
    + (* EBin *)
      destruct (typecheck env a) as [ta |] eqn:Ea.
      * destruct ta as [| | ta0 | aa ra].
        -- destruct (typecheck env b) as [tb |] eqn:Eb.
           ++ destruct tb as [| | tb0 | ab rb].
              ** apply in_app_or in Hg. destruct Hg as [Hg | Hg].
                 --- apply (IHn a); [lia | rewrite Ea; discriminate | exact Hg].
                 --- apply (IHn b); [lia | rewrite Eb; discriminate | exact Hg].
              ** simpl in Hne; rewrite Ea in Hne; simpl in Hne; try rewrite Eb in Hne; simpl in Hne; congruence.
              ** simpl in Hne; rewrite Ea in Hne; simpl in Hne; try rewrite Eb in Hne; simpl in Hne; congruence.
              ** simpl in Hne; rewrite Ea in Hne; simpl in Hne; try rewrite Eb in Hne; simpl in Hne; congruence.
           ++ simpl in Hne; rewrite Ea in Hne; simpl in Hne; try rewrite Eb in Hne; simpl in Hne; congruence.
        -- destruct (typecheck env b) as [tb |] eqn:Eb; simpl in Hne; rewrite Ea in Hne; simpl in Hne; try rewrite Eb in Hne; simpl in Hne; congruence.
        -- destruct (typecheck env b) as [tb |] eqn:Eb; simpl in Hne; rewrite Ea in Hne; simpl in Hne; try rewrite Eb in Hne; simpl in Hne; congruence.
        -- destruct (typecheck env b) as [tb |] eqn:Eb; simpl in Hne; rewrite Ea in Hne; simpl in Hne; try rewrite Eb in Hne; simpl in Hne; congruence.
      * destruct (typecheck env b) as [tb |] eqn:Eb; simpl in Hne; rewrite Ea in Hne; simpl in Hne; try rewrite Eb in Hne; simpl in Hne; congruence.
    + (* EArr *)
      destruct es as [| first rest].
      * contradiction.
      * simpl in Hsize. destruct (typecheck env first) as [t |] eqn:E1.
        -- destruct (forallb (fun e => match typecheck env e with
                                        | Some t' => if ty_eq_dec t t' then true else false
                                        | None => false
                                        end) rest) eqn:Ef.
           ++ apply in_app_or in Hg. destruct Hg as [Hg | Hg].
              ** apply (IHn first); [lia | rewrite E1; discriminate | exact Hg].
              ** apply in_concat in Hg. destruct Hg as [ys [Hin Hgy]].
                 apply in_map_iff in Hin. destruct Hin as [e' [Hys Hin]].
                 subst ys.
                 assert (Hcheck : typecheck env e' <> None).
                 { assert (Hall : (fun e => match typecheck env e with
                                            | Some t' => if ty_eq_dec t t' then true else false
                                            | None => false
                                            end) e' = true).
                   { exact (proj1 (forallb_forall (fun e => match typecheck env e with
                                                              | Some t' => if ty_eq_dec t t' then true else false
                                                              | None => false
                                                              end) rest) Ef e' Hin). }
                   destruct (typecheck env e') as [t' |] eqn:E2.
                   - discriminate.
                   - simpl in Hall. rewrite E2 in Hall. discriminate. }
                 assert (Hsz : (esize e' <= n)%nat).
                 { assert (Hin2 : In (esize e') (map esize rest))
                     by (apply in_map; exact Hin).
                   assert ((esize e' <= list_sum (map esize rest))%nat)
                     by (apply in_list_sum_le; exact Hin2).
                   simpl in Hsize. lia. }
                 apply (IHn e'); [exact Hsz | exact Hcheck | exact Hgy].
           ++ simpl in Hne. rewrite E1 in Hne. rewrite Ef in Hne. congruence.
        -- simpl in Hne. rewrite E1 in Hne. simpl in Hne. congruence.
    + (* EIndex: good case is (TArr, TInt) *)
      destruct (typecheck env a) as [ta |] eqn:Ea.
      * destruct ta as [| | ta0 | aa ra].
        -- destruct (typecheck env i) as [ti |] eqn:Ei; simpl in Hne; rewrite Ea in Hne; simpl in Hne; try rewrite Ei in Hne; simpl in Hne; congruence.
        -- destruct (typecheck env i) as [ti |] eqn:Ei; simpl in Hne; rewrite Ea in Hne; simpl in Hne; try rewrite Ei in Hne; simpl in Hne; congruence.
        -- destruct (typecheck env i) as [ti |] eqn:Ei.
           ++ destruct ti as [| | ti0 | ai ri].
              ** apply in_app_or in Hg. destruct Hg as [Hg | Hg].
                 --- apply (IHn a); [lia | rewrite Ea; discriminate | exact Hg].
                 --- apply (IHn i); [lia | rewrite Ei; discriminate | exact Hg].
              ** simpl in Hne; rewrite Ea in Hne; simpl in Hne; try rewrite Ei in Hne; simpl in Hne; congruence.
              ** simpl in Hne; rewrite Ea in Hne; simpl in Hne; try rewrite Ei in Hne; simpl in Hne; congruence.
              ** simpl in Hne; rewrite Ea in Hne; simpl in Hne; try rewrite Ei in Hne; simpl in Hne; congruence.
           ++ simpl in Hne; rewrite Ea in Hne; simpl in Hne; try rewrite Ei in Hne; simpl in Hne; congruence.
        -- destruct (typecheck env i) as [ti |] eqn:Ei; simpl in Hne; rewrite Ea in Hne; simpl in Hne; try rewrite Ei in Hne; simpl in Hne; congruence.
      * destruct (typecheck env i) as [ti |] eqn:Ei; simpl in Hne; rewrite Ea in Hne; simpl in Hne; try rewrite Ei in Hne; simpl in Hne; congruence.
    + (* ELen *)
      destruct (typecheck env e1) as [t |] eqn:E1.
      * destruct t as [| | t0 | a0 r0].
        -- apply (IHn e1); [lia | rewrite E1; discriminate | exact Hg].
        -- simpl in Hne. rewrite E1 in Hne. simpl in Hne. congruence.
        -- apply (IHn e1); [lia | rewrite E1; discriminate | exact Hg].
        -- simpl in Hne. rewrite E1 in Hne. simpl in Hne. congruence.
      * simpl in Hne. rewrite E1 in Hne. simpl in Hne. congruence.
    + (* ESum *)
      destruct (typecheck env e1) as [t |] eqn:E1.
      * destruct t as [| | t0 | a0 r0].
        -- apply (IHn e1); [lia | rewrite E1; discriminate | exact Hg].
        -- simpl in Hne. rewrite E1 in Hne. simpl in Hne. congruence.
        -- apply (IHn e1); [lia | rewrite E1; discriminate | exact Hg].
        -- simpl in Hne. rewrite E1 in Hne. simpl in Hne. congruence.
      * simpl in Hne. rewrite E1 in Hne. simpl in Hne. congruence.
    + (* ECall *)
      destruct (lookup env f) as [t |] eqn:El.
      * destruct t as [| | t0 | a0 r0].
        -- simpl in Hne. rewrite El in Hne. simpl in Hne. congruence.
        -- simpl in Hne. rewrite El in Hne. simpl in Hne. congruence.
        -- simpl in Hne. rewrite El in Hne. simpl in Hne. congruence.
        -- destruct Hg as [Hg | Hg].
           ++ subst g. exists a0, r0. exact El.
           ++ apply in_concat in Hg. destruct Hg as [ys [Hin Hgy]].
              apply in_map_iff in Hin. destruct Hin as [e' [Hys Hin]].
              subst ys.
              assert (Hcheck : typecheck env e' <> None).
              { simpl in Hne. rewrite El in Hne.
                destruct (Nat.eqb (length args) a0) eqn:Elen.
                - destruct (forallb (fun b => b)
                              (map (fun e => match typecheck env e with
                                            | Some TInt => true
                                            | _ => false
                                            end) args)) eqn:Efb.
                  + assert (Hall : (match typecheck env e' with
                                      | Some TInt => true
                                      | _ => false
                                      end) = true).
                    { assert (Hin2 : In (match typecheck env e' with
                                         | Some TInt => true
                                         | _ => false
                                         end)
                                  (map (fun e => match typecheck env e with
                                                | Some TInt => true
                                                | _ => false
                                                end) args))
                        by (exact (in_map (fun e => match typecheck env e with
                                                    | Some TInt => true
                                                    | _ => false
                                                    end) args e' Hin)).
                      exact (proj1 (forallb_forall (fun b : bool => b)
                                     (map (fun e => match typecheck env e with
                                                   | Some TInt => true
                                                   | _ => false
                                                   end) args)) Efb _ Hin2). }
                    destruct (typecheck env e') as [t' |] eqn:E2.
                    * discriminate.
                    * discriminate Hall.
                  + simpl in Hne. congruence.
                - simpl in Hne. congruence. }
              assert (Hsz : (esize e' <= n)%nat).
              { assert (Hin2 : In (esize e') (map esize args))
                  by (apply in_map; exact Hin).
                assert ((esize e' <= list_sum (map esize args))%nat)
                  by (apply in_list_sum_le; exact Hin2). lia. }
              apply (IHn e'); [exact Hsz | exact Hcheck | exact Hgy].
      * simpl in Hne. rewrite El in Hne. simpl in Hne. congruence.
Qed.

Lemma typecheck_calls_expr : forall env e,
  typecheck env e <> None ->
  forall g, In g (calls_of_expr e) ->
  exists arity ret, lookup env g = Some (TFn arity ret).
Proof.
  intros env e Hne g Hg.
  apply (typecheck_calls_expr_aux (esize e) e env); [lia | exact Hne | exact Hg].
Qed.

(* --- statement-level calls lemma --- *)

Definition let_vars_stmts (ss : list stmt) : list nat :=
  concat (map let_vars_of_stmt ss).

Lemma lookup_cons_neq : forall env x t g,
  g <> x -> lookup ((x, t) :: env) g = lookup env g.
Proof.
  intros env x t g Hneq. simpl.
  destruct (Nat.eq_dec g x) as [Heq | _]; [contradiction | reflexivity].
Qed.

Lemma typecheck_stmts_calls : forall ss env ret,
  typecheck_stmts env ret ss <> None ->
  forall g, In g (concat (map calls_of_stmt ss)) ->
  (exists arity ret0, lookup env g = Some (TFn arity ret0)) \/
  In g (let_vars_stmts ss).
Proof.
  induction ss as [| s rest IH]; intros env ret Hne g Hg.
  - simpl in Hg. contradiction.
  - simpl in Hg. apply in_app_or in Hg. destruct Hg as [Hg | Hg].
    + (* call in the head statement: its expression must check *)
      destruct s as [x e | x e | e | e]; simpl in Hg.
      * destruct (typecheck env e) as [t |] eqn:Ee.
        -- left. apply (typecheck_calls_expr env e);
             [rewrite Ee; discriminate | exact Hg].
        -- simpl in Hne. rewrite Ee in Hne. congruence.
      * destruct (lookup env x) as [tx |] eqn:Ex;
        destruct (typecheck env e) as [te |] eqn:Ee.
        -- left. apply (typecheck_calls_expr env e);
             [rewrite Ee; discriminate | exact Hg].
        -- simpl in Hne. rewrite Ex in Hne. simpl in Hne.
           try rewrite Ee in Hne. simpl in Hne. congruence.
        -- simpl in Hne. rewrite Ex in Hne. simpl in Hne.
           try rewrite Ee in Hne. simpl in Hne. congruence.
        -- simpl in Hne. rewrite Ex in Hne. simpl in Hne.
           try rewrite Ee in Hne. simpl in Hne. congruence.
      * destruct (typecheck env e) as [t |] eqn:Ee.
        -- left. apply (typecheck_calls_expr env e);
             [rewrite Ee; discriminate | exact Hg].
        -- simpl in Hne. rewrite Ee in Hne. congruence.
      * destruct (typecheck env e) as [t |] eqn:Ee.
        -- left. apply (typecheck_calls_expr env e);
             [rewrite Ee; discriminate | exact Hg].
        -- simpl in Hne. rewrite Ee in Hne. congruence.
    + (* call in the tail: thread the environment *)
      destruct s as [x e | x e | e | e].
      * destruct (typecheck env e) as [t |] eqn:Ee.
        -- assert (Hne' : typecheck_stmts ((x, t) :: env) ret rest <> None)
             by (simpl in Hne; rewrite Ee in Hne; exact Hne).
           destruct (IH ((x, t) :: env) ret Hne' g Hg) as [Hlook | Hlet].
           ++ destruct Hlook as [a [r Hr]].
              destruct (Nat.eq_dec g x) as [Heq | Hneq].
              ** right. subst g. simpl. left. reflexivity.
              ** left. exists a, r. rewrite <- (lookup_cons_neq env x t g Hneq). exact Hr.
           ++ right. simpl. right. exact Hlet.
        -- simpl in Hne. rewrite Ee in Hne. congruence.
      * destruct (lookup env x) as [tx |] eqn:Ex;
        destruct (typecheck env e) as [te |] eqn:Ee.
        -- destruct (ty_eq_dec tx te) as [Heq | Hneq].
           ++ assert (Hne' : typecheck_stmts env ret rest <> None).
              { simpl in Hne. rewrite Ex in Hne. rewrite Ee in Hne.
                destruct (ty_eq_dec tx te) as [Heq2 | Hneq2].
                - simpl in Hne. exact Hne.
                - contradiction. }
              destruct (IH env ret Hne' g Hg) as [Hlook | Hlet].
              ** left. exact Hlook.
              ** right. simpl. exact Hlet.
           ++ exfalso. simpl in Hne. rewrite Ex in Hne. rewrite Ee in Hne.
              destruct (ty_eq_dec tx te) as [Heq2 | Hneq2].
              ** contradiction.
              ** simpl in Hne. congruence.
        -- simpl in Hne. rewrite Ex in Hne. simpl in Hne.
           try rewrite Ee in Hne. simpl in Hne. congruence.
        -- simpl in Hne. rewrite Ex in Hne. simpl in Hne.
           try rewrite Ee in Hne. simpl in Hne. congruence.
        -- simpl in Hne. rewrite Ex in Hne. simpl in Hne.
           try rewrite Ee in Hne. simpl in Hne. congruence.
      * destruct (typecheck env e) as [t |] eqn:Ee.
        -- assert (Hne' : typecheck_stmts env ret rest <> None)
             by (simpl in Hne; rewrite Ee in Hne; exact Hne).
           destruct (IH env ret Hne' g Hg) as [Hlook | Hlet].
           ++ left. exact Hlook.
           ++ right. simpl. exact Hlet.
        -- simpl in Hne. rewrite Ee in Hne. congruence.
      * destruct (typecheck env e) as [t |] eqn:Ee.
        -- destruct ret as [t' |] eqn:Eret.
           ++ destruct (ty_eq_dec t t') as [Heq | Hneq].
              ** assert (Hne' : typecheck_stmts env (Some t') rest <> None).
                 { simpl in Hne. rewrite Ee in Hne.
                   destruct (ty_eq_dec t t') as [Heq2 | Hneq2].
                   - simpl in Hne. exact Hne.
                   - congruence. }
                 destruct (IH env (Some t') Hne' g Hg) as [Hlook | Hlet].
                 --- left. exact Hlook.
                 --- right. simpl. exact Hlet.
              ** exfalso. simpl in Hne. rewrite Ee in Hne.
                 destruct (ty_eq_dec t t') as [Heq2 | _].
                 --- contradiction.
                 --- simpl in Hne. congruence.
           ++ assert (Hne' : typecheck_stmts env (Some t) rest <> None)
                by (simpl in Hne; rewrite Ee in Hne; simpl in Hne; exact Hne).
              destruct (IH env (Some t) Hne' g Hg) as [Hlook | Hlet].
              ** left. exact Hlook.
              ** right. simpl. exact Hlet.
        -- simpl in Hne. rewrite Ee in Hne. congruence.
Qed.

(* --- function-level calls lemma --- *)

Lemma lookup_params : forall params genv g a r,
  lookup (fold_left (fun e p => (p, TInt) :: e) params genv) g = Some (TFn a r) ->
  lookup genv g = Some (TFn a r).
Proof.
  induction params as [| p ps IH]; intros genv g a r H.
  - simpl in H. exact H.
  - simpl in H.
    apply (IH ((p, TInt) :: genv) g a r) in H.
    simpl in H. destruct (Nat.eq_dec g p) as [Heq | Hneq].
    + subst g. discriminate H.
    + exact H.
Qed.

Lemma typecheck_fn_calls : forall genv f,
  typecheck_fn genv f <> None ->
  forall g, In g (calls_of_fn f) ->
  (exists arity ret, lookup genv g = Some (TFn arity ret)) \/ In g (let_vars f).
Proof.
  intros genv f Hne g Hg.
  unfold typecheck_fn in Hne. simpl in Hne.
  destruct (typecheck_stmts
              (fold_left (fun e p => (p, TInt) :: e) (fn_params f) genv)
              None (fn_body f)) as [[env' ret] |] eqn:E.
  - destruct ret as [t |].
    + assert (Hstmts : typecheck_stmts
                         (fold_left (fun e p => (p, TInt) :: e) (fn_params f) genv)
                         None (fn_body f) <> None)
        by (rewrite E; discriminate).
      destruct (typecheck_stmts_calls (fn_body f)
                  (fold_left (fun e p => (p, TInt) :: e) (fn_params f) genv)
                  None Hstmts g Hg) as [Hlook | Hlet].
      * left. destruct Hlook as [a [r Hr]]. exists a, r.
        apply (lookup_params (fn_params f) genv g a r). exact Hr.
      * right. exact Hlet.
    + congruence.
  - congruence.
Qed.

(* --- loop completeness: def-order acceptance implies topo success --- *)

Lemma find_ready_head : forall done f rest,
  ready done f = true -> find_ready done (f :: rest) = Some (f, rest).
Proof. intros done f rest Hr. simpl. rewrite Hr. reflexivity. Qed.

Lemma topo_loop_complete : forall fns done genv,
  typecheck_fns done fns = Some genv ->
  topo_loop (length fns) done fns <> None.
Proof.
  induction fns as [| f rest IH]; intros done genv Hcheck.
  - simpl. discriminate.
  - simpl in Hcheck.
    destruct (typecheck_fn done f) as [t |] eqn:Echk.
    + destruct t as [| | t0 | a0 r0].
      * simpl in Hcheck. congruence.
      * simpl in Hcheck. congruence.
      * simpl in Hcheck. congruence.
      * assert (Hrest : typecheck_fns ((fn_name f, TFn a0 r0) :: done) rest = Some genv)
          by (simpl in Hcheck; exact Hcheck).
        assert (Hready : ready done f = true).
        { unfold ready. apply (proj2 (forallb_forall _ _)). intros g Hg.
          assert (Hne' : typecheck_fn done f <> None)
            by (rewrite Echk; discriminate).
          destruct (typecheck_fn_calls done f Hne' g Hg) as [Hlook | Hlet].
          - destruct Hlook as [a [r Hr]].
            destruct (lookup done g) as [t2 |] eqn:El2.
            + reflexivity.
            + rewrite Hr in El2. discriminate.
          - destruct (lookup done g) as [t2 |] eqn:El2.
            + reflexivity.
            + apply (proj2 (existsb_exists _ _)). exists g. split.
              * exact Hlet.
              * apply Nat.eqb_refl. }
        change (length (f :: rest)) with (S (length rest)).
        cbn [topo_loop].
        rewrite (find_ready_head done f rest Hready).
        rewrite Echk. simpl.
        destruct (topo_loop (length rest) ((fn_name f, TFn a0 r0) :: done) rest)
          as [[genv' ord'] |] eqn:Erec.
        -- discriminate.
        -- exfalso. exact (IH ((fn_name f, TFn a0 r0) :: done) genv Hrest Erec).
    + simpl in Hcheck. congruence.
Qed.

(* --- program-level soundness of the topo checker --- *)

Lemma typecheck_prog_topo_sound : forall p,
  typecheck_prog_topo p = true ->
  exists ord genv,
    topo_loop (length (prog_fns p)) [] (prog_fns p) = Some (genv, ord) /\
    typecheck_fns [] ord = Some genv /\
    typecheck_stmts genv None (prog_stmts p) <> None.
Proof.
  intros p H. unfold typecheck_prog_topo in H.
  destruct (topo_loop (length (prog_fns p)) [] (prog_fns p)) as [[genv ord] |] eqn:E.
  - destruct (typecheck_fns [] ord) as [genv2 |] eqn:E2.
    + destruct (typecheck_stmts genv2 None (prog_stmts p)) as [x |] eqn:E3.
      * assert (Hsound : typecheck_fns [] ord = Some genv)
          by (exact (topo_loop_sound _ _ _ _ _ E)).
        assert (Hgeq : genv2 = genv).
        { rewrite E2 in Hsound. injection Hsound as Hgeq. exact Hgeq. }
        exists ord, genv. split; [reflexivity | split].
        -- exact Hsound.
        -- rewrite <- Hgeq. rewrite E3. discriminate.
      * discriminate H.
    + discriminate H.
  - discriminate H.
Qed.
