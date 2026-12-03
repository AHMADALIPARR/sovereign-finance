(* Phase 11.B — ML compiler: typed intermediate representation. *)
(* SPDX-License-Identifier: AGPL-3.0-only *)
(*
   The typed IR is the representation the lowering consumes. Every
   expression node carries the type assigned by Types.check_expr, so
   the type of a node has exactly one source of truth. The lowering
   pass (lowering.ml) consumes this representation, never the raw
   AST, which is what makes the type gate load-bearing: an untyped
   program cannot reach the lowering.

   Slot allocation mirrors grammar.hpp CodeGen: scalar slots 0..99,
   array blocks allocated from cell 100 upward, both counters
   monotonic across the whole program while the name map is reset per
   region (each function body, then the top-level statements).
*)

(* ---------- Typed expressions ---------- *)

type texpr = { ty : Types.ty; node : texpr_node; line : int }

and texpr_node =
  | TInt of int64
  | TVar of string
  | TNeg of texpr
  | TBin of Ast.binop * texpr * texpr
  | TArr of texpr list
  | TIndex of texpr * texpr
  | TLen of texpr
  | TSum of texpr
  | TCall of string * texpr list

type tstmt =
  | TLet of string * texpr
  | TAssign of string * texpr
  | TPrint of texpr
  | TReturn of texpr

type tfn_def =
  { name : string; params : string list; body : tstmt list; line : int }

type tprogram = { functions : tfn_def list; stmts : tstmt list }

let ( >>= ) r f = match r with Ok x -> f x | Error _ as e -> e

(* Annotate one expression. The type of every node comes from
   Types.check_expr; a failure here after the program passed the
   type gate is an internal inconsistency, reported as such. *)
let rec annotate (env : Types.env) (e : Ast.expr)
    : (texpr, string) result =
  Types.check_expr env e >>= fun ty ->
  let node : (texpr_node, string) result =
    match e.Ast.node with
    | Ast.Int n -> Ok (TInt n)
    | Ast.Var x -> Ok (TVar x)
    | Ast.Neg e1 ->
        annotate env e1 >>= fun a -> Ok (TNeg a)
    | Ast.Bin (op, a, b) ->
        annotate env a >>= fun ta ->
        annotate env b >>= fun tb -> Ok (TBin (op, ta, tb))
    | Ast.Arr es ->
        let rec go acc = function
          | [] -> Ok (TArr (List.rev acc))
          | x :: rest ->
              annotate env x >>= fun tx -> go (tx :: acc) rest
        in
        go [] es
    | Ast.Index (a, i) ->
        annotate env a >>= fun ta ->
        annotate env i >>= fun ti -> Ok (TIndex (ta, ti))
    | Ast.Len e1 -> annotate env e1 >>= fun a -> Ok (TLen a)
    | Ast.Sum e1 -> annotate env e1 >>= fun a -> Ok (TSum a)
    | Ast.Call (f, args) ->
        let rec go acc = function
          | [] -> Ok (TCall (f, List.rev acc))
          | x :: rest ->
              annotate env x >>= fun tx -> go (tx :: acc) rest
        in
        go [] args
  in
  node >>= fun n -> Ok { ty; node = n; line = e.Ast.line }

(* Annotate a function body. The environment holds the signatures of
   the functions already checked (its callees, by topological order)
   plus the function's own parameters (int64, per the v2 convention).
   All return statements must agree on one type. *)
let annotate_fn (genv : Types.env) (f : Ast.fn_def)
    : (tfn_def, string) result =
  let param_tys = List.map (fun _ -> Types.TInt) f.Ast.params in
  let local =
    List.fold_left2 (fun e p t -> Types.extend e p t) genv f.Ast.params
      param_tys
  in
  let rec go env ret_ty acc = function
    | [] -> (
        match ret_ty with
        | Some _ -> Ok (List.rev acc)
        | None ->
            Error
              (Printf.sprintf "function '%s' must end with return" f.Ast.name))
    | { Ast.snode = Ast.Return e } :: rest -> (
        annotate env e >>= fun te ->
        match ret_ty with
        | None -> go env (Some te.ty) (TReturn te :: acc) rest
        | Some t when t = te.ty -> go env ret_ty (TReturn te :: acc) rest
        | Some t ->
            Error
              (Printf.sprintf "function '%s' returns both %s and %s"
                 f.Ast.name (Types.ty_to_string t)
                 (Types.ty_to_string te.ty)))
    | { Ast.snode = Ast.Let (x, e) } :: rest ->
        annotate env e >>= fun te ->
        go (Types.extend env x te.ty) ret_ty (TLet (x, te) :: acc) rest
    | { Ast.snode = Ast.Assign (x, e) } :: rest ->
        annotate env e >>= fun te -> go env ret_ty (TAssign (x, te) :: acc) rest
    | { Ast.snode = Ast.Print e } :: rest ->
        annotate env e >>= fun te -> go env ret_ty (TPrint te :: acc) rest
  in
  go local None [] f.Ast.body >>= fun body ->
  Ok
    { name = f.Ast.name;
      params = f.Ast.params;
      body;
      line = f.Ast.line }

(* Annotate a whole program. Assumes the program already passed
   Types.check_program; per-node failures are internal errors. *)
let of_program (prog : Ast.program) : (tprogram, string) result =
  Types.check_order prog.Ast.functions >>= fun ordered ->
  let rec annotate_fns genv acc = function
    | [] -> Ok (genv, List.rev acc)
    | f :: rest -> (
        annotate_fn genv f >>= fun tf ->
        (* The return type is the type of the first Return in the
           body; every Return was already shown to agree. *)
        let ret =
          let rec find = function
            | [] -> Types.TInt (* unreachable: a checked body returns *)
            | TReturn te :: _ -> te.ty
            | _ :: r -> find r
          in
          find tf.body
        in
        let genv' =
          Types.extend genv f.Ast.name
            (Types.TFn (List.map (fun _ -> Types.TInt) f.Ast.params, ret))
        in
        annotate_fns genv' (tf :: acc) rest)
  in
  annotate_fns [] [] ordered >>= fun (genv, tfns) ->
  let rec annotate_top env acc = function
    | [] -> Ok { functions = tfns; stmts = List.rev acc }
    | { Ast.snode = Ast.Let (x, e) } :: rest ->
        annotate env e >>= fun te ->
        annotate_top (Types.extend env x te.ty) (TLet (x, te) :: acc) rest
    | { Ast.snode = Ast.Assign (x, e) } :: rest ->
        annotate env e >>= fun te ->
        annotate_top env (TAssign (x, te) :: acc) rest
    | { Ast.snode = Ast.Print e } :: rest ->
        annotate env e >>= fun te ->
        annotate_top env (TPrint te :: acc) rest
    | { Ast.snode = Ast.Return _ } :: _ -> Error "return outside function"
  in
  annotate_top genv [] prog.Ast.stmts

(* ---------- Slot allocation (mirrors CodeGen) ---------- *)

type allocator = {
  mutable next_scalar : int;
  mutable next_array : int;
  mutable names : (string * int) list;
  mutable array_bases : int list;
}

let fresh_allocator () =
  { next_scalar = 0; next_array = 100; names = []; array_bases = [] }

let begin_region a = a.names <- []

let scalar_limit = 100
let mem_size = 4096

let slot_of (a : allocator) (name : string) (create : bool)
    : (int, string) result =
  match List.assoc_opt name a.names with
  | Some s -> Ok s
  | None ->
      if not create then Error ("undefined variable '" ^ name ^ "'")
      else if a.next_scalar >= scalar_limit then
        Error "out of scalar slots (limit 100)"
      else
        let s = a.next_scalar in
        a.next_scalar <- a.next_scalar + 1;
        a.names <- (name, s) :: a.names;
        Ok s

let temp_slot (a : allocator) : (int, string) result =
  if a.next_scalar >= scalar_limit then
    Error "out of scalar slots for temporaries (limit 100)"
  else
    let s = a.next_scalar in
    a.next_scalar <- a.next_scalar + 1;
    Ok s

let alloc_array (a : allocator) (n : int) : (int, string) result =
  let base = a.next_array in
  a.next_array <- a.next_array + 1 + n;
  if a.next_array >= mem_size then
    Error "out of P-machine memory for array literal"
  else begin
    a.array_bases <- base :: a.array_bases;
    Ok base
  end

(* ---------- Lowered IR + checks ---------- *)

type ir = {
  code : Ast.instr list;
  fn_addr : (string * int) list;
  fn_arity : (string * int) list;
  scalar_slots_used : int;
  array_bases : int list;
}

(* Validate a lowered IR: the code ends with HALT, every slot and
   every jump/call target is in range (including unreachable code,
   which the stack analysis does not visit), and the stack analysis
   passes. Returns the stack analysis. *)
let check_ir (ir : ir) : (Effects.analysis, string) result =
  let code = ir.code in
  (match List.rev code with
   | [] -> Error "empty code"
   | last :: _ ->
       if last.Ast.op = Ast.Halt then Ok ()
       else Error "lowered code does not end with HALT")
  >>= fun () ->
  let n = List.length code in
  let call_target_ok target = target >= 0 && target < n in
  let rec check_slots = function
    | [] -> Ok ()
    | i :: rest ->
        (match i.Ast.op with
         | Ast.Lod | Ast.Sto ->
             if i.Ast.arg < 0L || i.Ast.arg >= Int64.of_int mem_size then
               Error
                 (Printf.sprintf "slot %Ld out of memory range" i.Ast.arg)
             else Ok ()
         | Ast.Jmp | Ast.Jz | Ast.Call ->
             if not (call_target_ok (Int64.to_int i.Ast.arg)) then
               Error
                 (Printf.sprintf "%s target %Ld out of range"
                    (Ast.op_name i.Ast.op) i.Ast.arg)
             else Ok ()
         | _ -> Ok ())
        >>= fun () -> check_slots rest
  in
  check_slots code >>= fun () ->
  (* CALL arity per pc: invert fn_addr (pc -> name) then look up the
     arity. A CALL whose target is not a function entry is an error. *)
  let arity_at pc target =
    match List.find_opt (fun (_, addr) -> addr = target) ir.fn_addr with
    | None ->
        Error
          (Printf.sprintf "CALL at pc %d targets %d, a non-function" pc
             target)
    | Some (name, _) -> (
        match List.assoc_opt name ir.fn_arity with
        | Some a -> Ok a
        | None -> Error ("no arity recorded for function '" ^ name ^ "'"))
  in
  let rec call_arities acc = function
    | [] -> Ok acc
    | (pc, i) :: rest ->
        if i.Ast.op = Ast.Call then
          arity_at pc (Int64.to_int i.Ast.arg) >>= fun a ->
          call_arities ((pc, a) :: acc) rest
        else call_arities acc rest
  in
  let indexed = List.mapi (fun pc i -> (pc, i)) code in
  call_arities [] indexed >>= fun arities ->
  Effects.analyze code arities
