(* Phase 11.B — ML compiler: semantic normalization. *)
(* SPDX-License-Identifier: AGPL-3.0-only *)
(*
   A transformation is applied only when the folded form evaluates
   the same subexpressions in the same order and fails identically:
     - constant folding over CLOSED literal subexpressions, using
       Int64_checked. If the checked operation fails (overflow,
       division by zero), the node is left unfolded, so the program
       still fails at runtime with the same failure instead of being
       rewritten into something else.
     - the safe identities 0+x, x+0, x-0, 1*x, x*1, x/1. Each keeps
       the subexpression x evaluated exactly once, so a failing x
       still fails and a printing x still prints.
   Deliberately NOT applied: x*0 -> 0, x-x -> 0, x%1 -> 0, -(-x) -> x.
   Each of those would swallow a failure of x (division by zero,
   overflow, INT64_MIN negation) and change the observable result.
   Dead-let elimination applies only to `let x = <literal>` with x
   unused: a literal cannot fail and has no effect.
*)

let ( >>= ) r f = match r with Ok x -> f x | Error _ as e -> e

let is_int = function Ast.Int _ -> true | _ -> false

let as_int = function Ast.Int n -> Some n | _ -> None

(* Fold one binary node when both operands are literals. Returns
   [Some folded] on success, [None] when the operation fails closed
   (the node is then left as it is). *)
let fold_bin (op : Ast.binop) (a : int64) (b : int64) : Ast.expr option =
  match Int64_checked.apply_bin op a b with
  | Ok v -> Some (Ast.Int v)
  | Error _ -> None

let rec normalize_expr (e : Ast.expr) : Ast.expr =
  match e with
  | Ast.Int _ | Ast.Var _ -> e
  | Ast.Neg e1 -> (
      let e1' = normalize_expr e1 in
      match as_int e1' with
      | Some n -> (
          match Int64_checked.neg n with
          | Ok v -> Ast.Int v
          | Error _ -> Ast.Neg e1')
      | None -> Ast.Neg e1')
  | Ast.Bin (op, a, b) -> (
      let a' = normalize_expr a in
      let b' = normalize_expr b in
      match as_int a', as_int b' with
      | Some x, Some y -> (
          match fold_bin op x y with Some f -> f | None -> Ast.Bin (op, a', b'))
      | _ -> (
          match op, a', b' with
          (* Safe identities: the folded form still evaluates x once. *)
          | Ast.Add, Ast.Int 0L, x -> x
          | Ast.Add, x, Ast.Int 0L -> x
          | Ast.Sub, x, Ast.Int 0L -> x
          | Ast.Mul, Ast.Int 1L, x -> x
          | Ast.Mul, x, Ast.Int 1L -> x
          | Ast.Div, x, Ast.Int 1L -> x
          | _ -> Ast.Bin (op, a', b')))
  | Ast.Arr es -> Ast.Arr (List.map normalize_expr es)
  | Ast.Index (a, i) -> Ast.Index (normalize_expr a, normalize_expr i)
  | Ast.Len e1 -> Ast.Len (normalize_expr e1)
  | Ast.Sum e1 -> Ast.Sum (normalize_expr e1)
  | Ast.Call (f, args) -> Ast.Call (f, List.map normalize_expr args)

(* Free variables of an expression (for dead-let elimination). *)
let rec free_vars acc = function
  | Ast.Int _ -> acc
  | Ast.Var x -> if List.mem x acc then acc else x :: acc
  | Ast.Neg e -> free_vars acc e
  | Ast.Bin (_, a, b) -> free_vars (free_vars acc a) b
  | Ast.Arr es -> List.fold_left free_vars acc es
  | Ast.Index (a, i) -> free_vars (free_vars acc a) i
  | Ast.Len e | Ast.Sum e -> free_vars acc e
  | Ast.Call (_, args) -> List.fold_left free_vars acc args

let free_vars_stmt acc = function
  | Ast.Let (_, e) | Ast.Assign (_, e) | Ast.Print e | Ast.Return e ->
      free_vars acc e

let normalize_stmt (s : Ast.stmt) : Ast.stmt =
  match s with
  | Ast.Let (x, e) -> Ast.Let (x, normalize_expr e)
  | Ast.Assign (x, e) -> Ast.Assign (x, normalize_expr e)
  | Ast.Print e -> Ast.Print (normalize_expr e)
  | Ast.Return e -> Ast.Return (normalize_expr e)

(* Drop `let x = <literal>` bindings whose variable is never used
   anywhere else in the program (functions and top-level statements).
   A literal cannot fail and has no effect, so the removal is
   semantics-preserving. *)
let normalize_program (prog : Ast.program) : Ast.program =
  let norm_fns =
    List.map
      (fun f -> { f with Ast.body = List.map normalize_stmt f.Ast.body })
      prog.Ast.functions
  in
  let norm_stmts = List.map normalize_stmt prog.Ast.stmts in
  let used =
    let acc = List.fold_left free_vars_stmt [] norm_stmts in
    List.fold_left
      (fun a f -> List.fold_left free_vars_stmt a f.Ast.body)
      acc norm_fns
  in
  let keep_stmt = function
    | Ast.Let (x, e) when is_int e && not (List.mem x used) -> false
    | _ -> true
  in
  { Ast.functions =
      List.map
        (fun f -> { f with Ast.body = List.filter keep_stmt f.Ast.body })
        norm_fns;
    Ast.stmts = List.filter keep_stmt norm_stmts }
