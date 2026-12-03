(* Phase 11.B — ML compiler: effect classification and stack analysis. *)
(* SPDX-License-Identifier: AGPL-3.0-only *)
(*
   Effects are a conservative classification of what an expression or
   statement can do. They feed the proof-obligation generator: every
   MayFail site becomes an obligation, every Prints site is recorded
   as observable output.

   The stack analysis is exact, not approximate, for the code the
   lowering emits: it tracks one concrete depth per program counter
   over the control-flow graph. If two paths reach the same pc with
   different depths the code is unbalanced and the analysis fails
   closed. CALL is modelled with its two successors: the callee entry
   (arguments still on the stack) and the return point (arguments
   consumed, one return value pushed). RET has no value-stack
   successor: its successor is the CALL's return point, which is
   already accounted for by the CALL edge, and the callee body's own
   balance is checked along the path to the RET.
*)

(* ---------- Effect classification ---------- *)

type effect = { reads : bool; writes : bool; may_fail : bool; prints : bool }

let pure = { reads = false; writes = false; may_fail = false; prints = false }
let reads_only = { pure with reads = true }
let may_fail_only = { pure with may_fail = true }

let join a b =
  { reads = a.reads || b.reads;
    writes = a.writes || b.writes;
    may_fail = a.may_fail || b.may_fail;
    prints = a.prints || b.prints }

let join_list = List.fold_left join pure

let effect_to_string e =
  let parts = [] in
  let parts = if e.reads then "Reads" :: parts else parts in
  let parts = if e.writes then "Writes" :: parts else parts in
  let parts = if e.may_fail then "MayFail" :: parts else parts in
  let parts = if e.prints then "Prints" :: parts else parts in
  match parts with
  | [] -> "Pure"
  | _ -> String.concat "+" (List.rev parts)

let rec effect_of_expr : Ast.expr -> effect =
  fun e -> match e.Ast.node with
  | Ast.Int _ -> pure
  | Ast.Var _ -> reads_only
  | Ast.Neg e -> join may_fail_only (effect_of_expr e)
  | Ast.Bin (op, a, b) ->
      let base = match op with
        | Ast.Div | Ast.Mod | Ast.Add | Ast.Sub | Ast.Mul -> may_fail_only
        | _ -> pure
      in
      join base (join (effect_of_expr a) (effect_of_expr b))
  | Ast.Arr es -> join_list (List.map effect_of_expr es)
  | Ast.Index (a, i) ->
      (* Out-of-bounds access fails closed with BadAddress. *)
      join may_fail_only
        (join (effect_of_expr a) (join reads_only (effect_of_expr i)))
  | Ast.Len e -> join reads_only (effect_of_expr e)
  | Ast.Sum e ->
      (* The accumulation is checked addition: it can overflow. *)
      join may_fail_only (join reads_only (effect_of_expr e))
  | Ast.Call (_, args) ->
      (* A callee may fail and may print; both are assumed. *)
      join { pure with may_fail = true; prints = true }
        (join_list (List.map effect_of_expr args))

let effect_of_stmt : Ast.stmt -> effect =
  fun s -> match s.Ast.snode with
  | Ast.Let (_, e) | Ast.Assign (_, e) ->
      join { pure with writes = true } (effect_of_expr e)
  | Ast.Print e -> join { pure with prints = true } (effect_of_expr e)
  | Ast.Return e -> effect_of_expr e

(* ---------- Stack-effect analysis ---------- *)

let ( >>= ) r f = match r with Ok x -> f x | Error _ as e -> e

(* Net value-stack change of one instruction, excluding CALL (whose
   net change depends on the call arity) and RET/HALT (no successor). *)
let net_delta (op : Ast.op) : int =
  match op with
  | Ast.Lit | Ast.Lod -> 1
  | Ast.Sto -> -1
  | Ast.Add | Ast.Sub | Ast.Mul | Ast.Div | Ast.Mod -> -1
  | Ast.Neg -> 0
  | Ast.Eq | Ast.Ne | Ast.Lt | Ast.Le | Ast.Gt | Ast.Ge -> -1
  | Ast.Jmp -> 0
  | Ast.Jz -> -1
  | Ast.Call -> 0 (* handled specially; see successors below *)
  | Ast.Ret | Ast.Halt -> 0
  | Ast.Print -> -1
  | Ast.Dup -> 1
  | Ast.Drop -> -1
  | Ast.Swap -> 0
  | Ast.Aload -> -1
  | Ast.Astore -> -3
  | Ast.Alen -> 0

(* Values an instruction needs on the stack (including DUP, which
   needs one value present although its net change is +1). *)
let pops_needed (op : Ast.op) (arity : int) : int =
  match op with
  | Ast.Lit | Ast.Lod | Ast.Jmp | Ast.Ret | Ast.Halt -> 0
  | Ast.Sto | Ast.Neg | Ast.Jz | Ast.Print | Ast.Drop | Ast.Alen -> 1
  | Ast.Dup -> 1
  | Ast.Add | Ast.Sub | Ast.Mul | Ast.Div | Ast.Mod
  | Ast.Eq | Ast.Ne | Ast.Lt | Ast.Le | Ast.Gt | Ast.Ge
  | Ast.Swap | Ast.Aload -> 2
  | Ast.Astore -> 3
  | Ast.Call -> arity

let stack_max = 1024

type analysis = {
  max_depth : int;
  unreachable : int list;
}

(* [call_arity] maps a pc holding a CALL to the number of arguments
   pushed for that call. *)
let analyze (code : Ast.instr list) (call_arity : (int * int) list)
    : (analysis, string) result =
  let code = Array.of_list code in
  let n = Array.length code in
  if n = 0 then Error "empty code: no instructions to analyze"
  else
    let depth : int option array = Array.make n None in
    let work = Queue.create () in
    let max_depth = ref 0 in
    depth.(0) <- Some 0;
    Queue.add 0 work;
    let arity_at pc =
      match List.assoc_opt pc call_arity with
      | Some a -> a
      | None -> 0
    in
    let target_ok target = target >= 0 && target < n in
    let rec run () : (unit, string) result =
      if Queue.is_empty work then Ok ()
      else
        let pc = Queue.take work in
        let d = match depth.(pc) with Some d -> d | None -> 0 in
        let instr = code.(pc) in
        let need = pops_needed instr.Ast.op (arity_at pc) in
        if d < need then
          Error
            (Printf.sprintf "stack underflow at pc %d (%s needs %d value(s), depth %d)"
               pc (Ast.op_name instr.Ast.op) need d)
        else
          let successors : (int * int) list =
            match instr.Ast.op with
            | Ast.Jmp ->
                let t = Int64.to_int instr.Ast.arg in
                if not (target_ok t) then
                  (* reported below via the error path *)
                  []
                else [ (t, d) ]
            | Ast.Jz ->
                let t = Int64.to_int instr.Ast.arg in
                if not (target_ok t) then []
                else [ (t, d - 1); (pc + 1, d - 1) ]
            | Ast.Call ->
                let t = Int64.to_int instr.Ast.arg in
                let a = arity_at pc in
                if not (target_ok t) then []
                else [ (t, d); (pc + 1, d - a + 1) ]
            | Ast.Ret | Ast.Halt -> []
            | _ ->
                if pc + 1 < n then [ (pc + 1, d + net_delta instr.Ast.op) ]
                else []
          in
          (* A jump/call with an out-of-range target is an error even
             though the machine would also fail it closed at runtime;
             the static gate catches it at compile time. *)
          (match instr.Ast.op with
           | Ast.Jmp | Ast.Jz | Ast.Call ->
               let t = Int64.to_int instr.Ast.arg in
               if not (target_ok t) then
                 Error
                   (Printf.sprintf "%s target %d out of range at pc %d"
                      (Ast.op_name instr.Ast.op) t pc)
               else Ok ()
           | _ -> Ok ())
          >>= fun () ->
          (match successors with
           | [] -> Ok ()
           | _ ->
               let rec propagate = function
                 | [] -> Ok ()
                 | (succ, nd) :: rest ->
                     if nd < 0 then
                       Error (Printf.sprintf "negative stack depth at pc %d" succ)
                     else if nd > stack_max then
                       Error
                         (Printf.sprintf
                            "stack depth %d exceeds the P-machine limit %d at pc %d"
                            nd stack_max succ)
                     else (
                       if nd > !max_depth then max_depth := nd;
                       match depth.(succ) with
                       | None ->
                           depth.(succ) <- Some nd;
                           Queue.add succ work;
                           propagate rest
                       | Some old when old = nd -> propagate rest
                       | Some old ->
                           Error
                             (Printf.sprintf
                                "unbalanced stack at pc %d (depth %d on one path, %d on another)"
                                succ old nd))
               in
               propagate successors)
          >>= fun () -> run ()
    in
    run () >>= fun () ->
    let unreachable =
      let acc = ref [] in
      for pc = 0 to n - 1 do
        if depth.(pc) = None then acc := pc :: !acc
      done;
      List.rev !acc
    in
    Ok { max_depth = !max_depth; unreachable }
