(* Phase 11.B — ML compiler: type checker for the admitted subset. *)
(* SPDX-License-Identifier: AGPL-3.0-only *)
(*
   Types: TInt (signed int64), TBool (comparison results only),
   TArr (homogeneous arrays), TFn (non-recursive functions).
   Comparisons require int64 operands and produce TBool, exactly as
   the P-machine comparison ops consume int64s and push 0/1.
   len(a) requires an array and returns TInt; sum(a) requires an
   array of TInt and returns TInt. Empty array literals are typed
   TArr TInt by convention (the C++ grammar accepts [] and the
   P-machine handles length 0).

   Functions are checked in topological order over the call graph
   (callees first). A cycle is recursion and is rejected, matching
   the v2 rule in grammar.hpp. A call to a function defined later in
   the program is therefore accepted, exactly as in the C++ grammar,
   because its signature is known by the time the caller is checked.

   This checker is a compiler gate, not a proof: it does not
   substitute for the Coq theories in phase-11b/coq/.
*)

(* Result plumbing (same two operators as Ast; each file
   defines its own copy so no file depends on Ast's parser). *)
let ( >>= ) r f = match r with Ok x -> f x | Error _ as e -> e
let ( >>| ) r f = match r with Ok x -> Ok (f x) | Error _ as e -> e

type ty =
  | TInt
  | TBool
  | TArr of ty
  | TFn of ty list * ty

let rec ty_to_string = function
  | TInt -> "int64"
  | TBool -> "bool"
  | TArr t -> "array<" ^ ty_to_string t ^ ">"
  | TFn (ps, r) ->
      "fn(" ^ String.concat ", " (List.map ty_to_string ps) ^ ") -> "
      ^ ty_to_string r

type env = (string * ty) list

let lookup (env : env) (x : string) : ty option =
  try Some (List.assoc x env) with Not_found -> None

let extend (env : env) (x : string) (t : ty) : env = (x, t) :: env

let is_arith : Ast.binop -> bool = function
  | Ast.Add | Ast.Sub | Ast.Mul | Ast.Div | Ast.Mod -> true
  | _ -> false

let is_cmp : Ast.binop -> bool = function
  | Ast.Eq | Ast.Ne | Ast.Lt | Ast.Le | Ast.Gt | Ast.Ge -> true
  | _ -> false

let rec check_expr (env : env) (e : Ast.expr) : (ty, string) result =
  match e.Ast.node with
  | Ast.Int _ -> Ok TInt
  | Ast.Var x -> (
      match lookup env x with
      | Some t -> Ok t
      | None -> Error ("undefined variable '" ^ x ^ "'"))
  | Ast.Neg e1 -> (
      match check_expr env e1 with
      | Ok TInt -> Ok TInt
      | Ok t -> Error ("unary minus requires int64, got " ^ ty_to_string t)
      | Error _ as err -> err)
  | Ast.Bin (op, a, b) -> (
      match check_expr env a, check_expr env b with
      | Ok TInt, Ok TInt ->
          if is_arith op then Ok TInt
          else if is_cmp op then Ok TBool
          else Error "unreachable operator"
      | Ok ta, Ok tb ->
          Error
            ("operator " ^ Ast.binop_name op ^ " requires int64 operands, got "
            ^ ty_to_string ta ^ " and " ^ ty_to_string tb)
      | Error _ as err, _ -> err
      | _, (Error _ as err) -> err)
  | Ast.Arr [] -> Ok (TArr TInt)
  | Ast.Arr (first :: rest) -> (
      match check_expr env first with
      | Error _ as err -> err
      | Ok t ->
          let rec all_same = function
            | [] -> Ok (TArr t)
            | e :: es -> (
                match check_expr env e with
                | Ok t' when t' = t -> all_same es
                | Ok t' ->
                    Error
                      ("array literal mixes " ^ ty_to_string t ^ " and "
                      ^ ty_to_string t')
                | Error _ as err -> err)
          in
          all_same rest)
  | Ast.Index (a, i) -> (
      match check_expr env a, check_expr env i with
      | Ok (TArr t), Ok TInt -> Ok t
      | Ok t, Ok TInt ->
          Error ("indexing a non-array value of type " ^ ty_to_string t)
      | Ok _, Ok ti ->
          Error ("array index requires int64, got " ^ ty_to_string ti)
      | Error _ as err, _ -> err
      | _, (Error _ as err) -> err)
  | Ast.Len e -> (
      match check_expr env e with
      | Ok (TArr _) -> Ok TInt
      | Ok t -> Error ("len() requires an array, got " ^ ty_to_string t)
      | Error _ as err -> err)
  | Ast.Sum e -> (
      match check_expr env e with
      | Ok (TArr TInt) -> Ok TInt
      | Ok (TArr t) ->
          Error ("sum() requires an array of int64, got array<" ^ ty_to_string t ^ ">")
      | Ok t -> Error ("sum() requires an array, got " ^ ty_to_string t)
      | Error _ as err -> err)
  | Ast.Call (f, args) -> (
      match lookup env f with
      | None -> Error ("unknown function '" ^ f ^ "'")
      | Some (TFn (params, ret)) ->
          if List.length args <> List.length params then
            Error
              (Printf.sprintf "function '%s' takes %d argument(s), got %d" f
                 (List.length params) (List.length args))
          else
            let rec check_args = function
              | [], [] -> Ok ret
              | a :: rest_a, p :: rest_p -> (
                  match check_expr env a with
                  | Ok t when t = p -> check_args (rest_a, rest_p)
                  | Ok t ->
                      Error
                        ("argument of '" ^ f ^ "' has type " ^ ty_to_string t
                       ^ ", expected " ^ ty_to_string p)
                  | Error _ as err -> err)
              | _ -> Error "unreachable arity"
            in
            check_args (args, params)
      | Some t ->
          Error ("'" ^ f ^ "' is not a function (type " ^ ty_to_string t ^ ")"))

(* Collect the function names called anywhere in a statement/expression. *)
let rec called_in_expr acc e = match e.Ast.node with
  | Ast.Int _ | Ast.Var _ -> acc
  | Ast.Neg e -> called_in_expr acc e
  | Ast.Bin (_, a, b) -> called_in_expr (called_in_expr acc a) b
  | Ast.Arr es -> List.fold_left called_in_expr acc es
  | Ast.Index (a, i) -> called_in_expr (called_in_expr acc a) i
  | Ast.Len e | Ast.Sum e -> called_in_expr acc e
  | Ast.Call (f, args) ->
      List.fold_left called_in_expr (f :: acc) args

let called_in_stmt acc s = match s.Ast.snode with
  | Ast.Let (_, e) | Ast.Assign (_, e) | Ast.Print e | Ast.Return e ->
      called_in_expr acc e

let called_in_fn (f : Ast.fn_def) : string list =
  List.fold_left called_in_stmt [] f.body

(* Topological order over the call graph (callees first). Returns the
   function definitions in check order, or an error for an unknown
   callee or a recursion cycle. *)
let check_order (fns : Ast.fn_def list) : (Ast.fn_def list, string) result =
  let names = List.map (fun f -> f.Ast.name) fns in
  (* Validate every callee is a defined function. *)
  let rec validate = function
    | [] -> Ok ()
    | f :: rest -> (
        match List.find_opt (fun c -> not (List.mem c names)) (called_in_fn f) with
        | Some unknown ->
            Error
              (Printf.sprintf "function '%s' calls undefined function '%s'" f.Ast.name
                 unknown)
        | None -> validate rest)
  in
  validate fns >>= fun () ->
  (* Kahn's algorithm: a function is ready when all its callees are done. *)
  let done_names = ref [] in
  let remaining = ref fns in
  let ordered = ref [] in
  let rec step () =
    match !remaining with
    | [] -> Ok (List.rev !ordered)
    | _ -> (
        let ready, not_ready =
          List.partition
            (fun f ->
              List.for_all
                (fun c -> List.mem c !done_names)
                (called_in_fn f))
            !remaining
        in
        match ready with
        | [] ->
            let cycle =
              String.concat ", " (List.map (fun f -> f.Ast.name) !remaining)
            in
            Error ("recursion not supported (cycle among: " ^ cycle ^ ")")
        | _ ->
            List.iter
              (fun f ->
                done_names := f.Ast.name :: !done_names;
                ordered := f :: !ordered)
              ready;
            remaining := not_ready;
            step ())
  in
  step ()

(* Check one function body. The environment holds the signatures of
   all functions already checked (its callees, by topological order)
   plus the function's own parameters. Returns the signature. *)
let check_fn (env : env) (f : Ast.fn_def) : ((ty list * ty), string) result =
  let param_tys = List.map (fun _ -> TInt) f.Ast.params in
  (* Parameters are int64 in the v2 calling convention: the P-machine
     carries only int64 values in slots. A parameter of another type
     cannot be represented, so the checker fixes them to TInt. *)
  let local =
    List.fold_left2 (fun e p t -> extend e p t) env f.Ast.params param_tys
  in
  let rec check_body env ret_ty = function
    | [] -> (
        match ret_ty with
        | Some t -> Ok t
        | None ->
            Error
              (Printf.sprintf "function '%s' must end with return" f.Ast.name))
    | { Ast.snode = Ast.Return e } :: rest -> (
        match check_expr env e with
        | Error _ as err -> err
        | Ok t -> (
            match ret_ty with
            | None -> check_body env (Some t) rest
            | Some t' when t' = t -> check_body env ret_ty rest
            | Some t' ->
                Error
                  (Printf.sprintf
                     "function '%s' returns both %s and %s" f.Ast.name
                     (ty_to_string t') (ty_to_string t))))
    | { Ast.snode = Ast.Let (x, e) } :: rest -> (
        match check_expr env e with
        | Error _ as err -> err
        | Ok t -> check_body (extend env x t) ret_ty rest)
    | { Ast.snode = Ast.Assign (x, e) } :: rest -> (
        match lookup env x, check_expr env e with
        | None, _ -> Error ("assignment to undefined variable '" ^ x ^ "'")
        | Some t, Ok t' when t = t' -> check_body env ret_ty rest
        | Some t, Ok t' ->
            Error
              ("assignment to '" ^ x ^ "' has type " ^ ty_to_string t'
              ^ ", variable has type " ^ ty_to_string t)
        | _, (Error _ as err) -> err)
    | { Ast.snode = Ast.Print e } :: rest -> (
        match check_expr env e with
        | Error _ as err -> err
        | Ok _ -> check_body env ret_ty rest)
  in
  check_body local None f.Ast.body >>= fun ret ->
  Ok (param_tys, ret)

(* Check a whole program. Returns the global environment (function
   signatures) together with the environment after the top-level
   statements, for the lowering pass. *)
let check_program (prog : Ast.program) : (env, string) result =
  check_order prog.Ast.functions >>= fun ordered ->
  let rec check_fns env = function
    | [] -> Ok env
    | f :: rest -> (
        check_fn env f >>= fun (params, ret) ->
        check_fns (extend env f.Ast.name (TFn (params, ret))) rest)
  in
  check_fns [] ordered >>= fun genv ->
  let rec check_top env = function
    | [] -> Ok env
    | { Ast.snode = Ast.Let (x, e) } :: rest -> (
        match check_expr env e with
        | Error _ as err -> err
        | Ok t -> check_top (extend env x t) rest)
    | { Ast.snode = Ast.Assign (x, e) } :: rest -> (
        match lookup env x, check_expr env e with
        | None, _ -> Error ("assignment to undefined variable '" ^ x ^ "'")
        | Some t, Ok t' when t = t' -> check_top env rest
        | Some t, Ok t' ->
            Error
              ("assignment to '" ^ x ^ "' has type " ^ ty_to_string t'
              ^ ", variable has type " ^ ty_to_string t)
        | _, (Error _ as err) -> err)
    | { Ast.snode = Ast.Print e } :: rest -> (
        match check_expr env e with
        | Error _ as err -> err
        | Ok _ -> check_top env rest)
    | { Ast.snode = Ast.Return _ } :: _ -> Error "return outside function"
  in
  check_top genv prog.Ast.stmts
