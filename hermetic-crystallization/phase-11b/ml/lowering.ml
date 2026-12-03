(* Phase 11.B — ML compiler: deterministic lowering to the P-machine. *)
(* SPDX-License-Identifier: AGPL-3.0-only *)
(*
   This lowering mirrors hermetic-crystallization/src/grammar.hpp
   CodeGen instruction for instruction, including:
     - entry JMP to main, functions emitted first, HALT at the end;
     - the v2 calling convention (caller pushes arguments in order;
       callee prologue pops them into parameter slots in reverse
       order; return leaves the value and RETs; no recursion);
     - scalar slots 0..99, array blocks from cell 100;
     - sum(a) expanded into the same loop CodeGen emits;
     - CALL targets patched by name after all functions are placed.
   Source locations ARE preserved (PH11B-ML-002, discharged):
   every instruction is emitted with the source line of the AST
   node that produced it, so the disassembly shows "; line N"
   annotations. Only the synthetic entry JMP and the final HALT,
   which correspond to no source node, keep line 0.
*)

let ( >>= ) r f = match r with Ok x -> f x | Error _ as e -> e

type state = {
  mutable code : Ast.instr list;
  alloc : Ir.allocator;
  mutable fn_arity : (string * int) list;
  mutable fn_addr : (string * int) list;
  mutable patches : (int * string) list;
  mutable in_function : bool;
  mutable current_fn : string;
  mutable saw_return : bool;
}

let fresh_state () =
  { code = [];
    alloc = Ir.fresh_allocator ();
    fn_arity = [];
    fn_addr = [];
    patches = [];
    in_function = false;
    current_fn = "";
    saw_return = false }

let emit st op arg line =
  let instr = { Ast.op; arg; line } in
  st.code <- st.code @ [ instr ];
  List.length st.code - 1

let patch st idx target =
  st.code <-
    List.mapi
      (fun i instr ->
        if i = idx then { instr with Ast.arg = Int64.of_int target } else instr)
      st.code

let op_of_binop : Ast.binop -> Ast.op = function
  | Ast.Add -> Ast.Add
  | Ast.Sub -> Ast.Sub
  | Ast.Mul -> Ast.Mul
  | Ast.Div -> Ast.Div
  | Ast.Mod -> Ast.Mod
  | Ast.Eq -> Ast.Eq
  | Ast.Ne -> Ast.Ne
  | Ast.Lt -> Ast.Lt
  | Ast.Le -> Ast.Le
  | Ast.Gt -> Ast.Gt
  | Ast.Ge -> Ast.Ge

let rec gen_expr st (e : Ir.texpr) : (unit, string) result =
  match e.Ir.node with
  | Ir.TInt n -> let _ = emit st Ast.Lit n e.Ir.line in Ok ()
  | Ir.TVar name ->
      Ir.slot_of st.alloc name false >>= fun slot ->
      let _ = emit st Ast.Lod (Int64.of_int slot) e.Ir.line in
      Ok ()
  | Ir.TNeg e1 ->
      gen_expr st e1 >>= fun () ->
      let _ = emit st Ast.Neg 0L e.Ir.line in
      Ok ()
  | Ir.TBin (op, a, b) ->
      gen_expr st a >>= fun () ->
      gen_expr st b >>= fun () ->
      let _ = emit st (op_of_binop op) 0L e.Ir.line in
      Ok ()
  | Ir.TArr es ->
      Ir.alloc_array st.alloc (List.length es) >>= fun base ->
      let _ = emit st Ast.Lit (Int64.of_int base) e.Ir.line in
      let _ = emit st Ast.Lit (Int64.of_int (List.length es)) e.Ir.line in
      let _ = emit st Ast.Sto (Int64.of_int base) e.Ir.line in
      let rec store i = function
        | [] -> Ok ()
        | x :: rest ->
            let _ = emit st Ast.Lit (Int64.of_int base) e.Ir.line in
            let _ = emit st Ast.Lit (Int64.of_int i) e.Ir.line in
            gen_expr st x >>= fun () ->
            let _ = emit st Ast.Astore 0L e.Ir.line in
            store (i + 1) rest
      in
      store 0 es >>= fun () ->
      let _ = emit st Ast.Lit (Int64.of_int base) e.Ir.line in
      Ok ()
  | Ir.TIndex (a, i) ->
      gen_expr st a >>= fun () ->
      gen_expr st i >>= fun () ->
      let _ = emit st Ast.Aload 0L e.Ir.line in
      Ok ()
  | Ir.TLen e1 ->
      gen_expr st e1 >>= fun () ->
      let _ = emit st Ast.Alen 0L e.Ir.line in
      Ok ()
  | Ir.TSum e1 -> gen_sum st e1 e.Ir.line
  | Ir.TCall (name, args) ->
      (match List.assoc_opt name st.fn_arity with
       | None -> Error ("unknown function '" ^ name ^ "'")
       | Some arity ->
           if List.length args <> arity then
             Error
               (Printf.sprintf "function '%s' takes %d argument(s), got %d"
                  name arity (List.length args))
           else if st.in_function && name = st.current_fn then
             Error
               (Printf.sprintf
                  "recursion not supported in v2 (function '%s')" name)
           else Ok ())
      >>= fun () ->
      let rec gen_args = function
        | [] -> Ok ()
        | a :: rest -> gen_expr st a >>= fun () -> gen_args rest
      in
      gen_args args >>= fun () ->
      let idx = emit st Ast.Call 0L e.Ir.line in
      st.patches <- (idx, name) :: st.patches;
      Ok ()

(* sum(a): acc=0; i=0; loop: if i>=len(a) goto end; acc+=a[i]; i++;
   goto loop; end: acc. Mirrors CodeGen::gen_sum exactly. *)
and gen_sum st (arr : Ir.texpr) (line : int) : (unit, string) result =
  Ir.temp_slot st.alloc >>= fun t_base ->
  Ir.temp_slot st.alloc >>= fun t_acc ->
  Ir.temp_slot st.alloc >>= fun t_i ->
  gen_expr st arr >>= fun () ->
  let _ = emit st Ast.Sto (Int64.of_int t_base) line in
  let _ = emit st Ast.Lit 0L line in
  let _ = emit st Ast.Sto (Int64.of_int t_acc) line in
  let _ = emit st Ast.Lit 0L line in
  let _ = emit st Ast.Sto (Int64.of_int t_i) line in
  let loop = List.length st.code in
  let _ = emit st Ast.Lod (Int64.of_int t_i) line in
  let _ = emit st Ast.Lod (Int64.of_int t_base) line in
  let _ = emit st Ast.Alen 0L line in
  let _ = emit st Ast.Lt 0L line in
  let jz = emit st Ast.Jz 0L line in
  let _ = emit st Ast.Lod (Int64.of_int t_base) line in
  let _ = emit st Ast.Lod (Int64.of_int t_i) line in
  let _ = emit st Ast.Aload 0L line in
  let _ = emit st Ast.Lod (Int64.of_int t_acc) line in
  let _ = emit st Ast.Add 0L line in
  let _ = emit st Ast.Sto (Int64.of_int t_acc) line in
  let _ = emit st Ast.Lod (Int64.of_int t_i) line in
  let _ = emit st Ast.Lit 1L line in
  let _ = emit st Ast.Add 0L line in
  let _ = emit st Ast.Sto (Int64.of_int t_i) line in
  let _ = emit st Ast.Jmp (Int64.of_int loop) line in
  patch st jz (List.length st.code);
  let _ = emit st Ast.Lod (Int64.of_int t_acc) line in
  Ok ()

let gen_stmt st (s : Ir.tstmt) : (unit, string) result =
  match s with
  | Ir.TReturn e ->
      if not st.in_function then Error "return outside function"
      else
        gen_expr st e >>= fun () ->
        let _ = emit st Ast.Ret 0L e.Ir.line in
        st.saw_return <- true;
        Ok ()
  | Ir.TLet (name, e) ->
      Ir.slot_of st.alloc name true >>= fun slot ->
      gen_expr st e >>= fun () ->
      let _ = emit st Ast.Sto (Int64.of_int slot) e.Ir.line in
      Ok ()
  | Ir.TAssign (name, e) ->
      Ir.slot_of st.alloc name false >>= fun slot ->
      gen_expr st e >>= fun () ->
      let _ = emit st Ast.Sto (Int64.of_int slot) e.Ir.line in
      Ok ()
  | Ir.TPrint e ->
      gen_expr st e >>= fun () ->
      let _ = emit st Ast.Print 0L e.Ir.line in
      Ok ()

let gen_function st (f : Ir.tfn_def) : (unit, string) result =
  Ir.begin_region st.alloc;
  st.fn_addr <- (f.Ir.name, List.length st.code) :: st.fn_addr;
  let rec param_slots acc = function
    | [] -> Ok (List.rev acc)
    | p :: rest ->
        Ir.slot_of st.alloc p true >>= fun s -> param_slots (s :: acc) rest
  in
  param_slots [] f.Ir.params >>= fun slots ->
  (* Prologue: pop arguments into parameter slots, last parameter first. *)
  List.iter
    (fun s -> let _ = emit st Ast.Sto (Int64.of_int s) f.Ir.line in ())
    (List.rev slots);
  st.in_function <- true;
  st.current_fn <- f.Ir.name;
  st.saw_return <- false;
  let rec gen_body = function
    | [] -> Ok ()
    | s :: rest -> gen_stmt st s >>= fun () -> gen_body rest
  in
  gen_body f.Ir.body >>= fun () ->
  if not st.saw_return then
    Error
      (Printf.sprintf "function '%s' must end with return" f.Ir.name)
  else begin
    st.in_function <- false;
    st.current_fn <- "";
    Ok ()
  end

let lower (prog : Ir.tprogram) : (Ir.ir, string) result =
  let st = fresh_state () in
  let rec collect_arity = function
    | [] -> Ok ()
    | f :: rest ->
        if List.mem_assoc f.Ir.name st.fn_arity then
          Error (Printf.sprintf "duplicate function '%s'" f.Ir.name)
        else begin
          st.fn_arity <-
            (f.Ir.name, List.length f.Ir.params) :: st.fn_arity;
          collect_arity rest
        end
  in
  collect_arity prog.Ir.functions >>= fun () ->
  let jmp_main = emit st Ast.Jmp 0L 0 in
  let rec gen_fns = function
    | [] -> Ok ()
    | f :: rest -> gen_function st f >>= fun () -> gen_fns rest
  in
  gen_fns prog.Ir.functions >>= fun () ->
  patch st jmp_main (List.length st.code);
  Ir.begin_region st.alloc;
  st.in_function <- false;
  let rec gen_top = function
    | [] -> Ok ()
    | s :: rest -> gen_stmt st s >>= fun () -> gen_top rest
  in
  gen_top prog.Ir.stmts >>= fun () ->
  let _ = emit st Ast.Halt 0L 0 in
  let rec resolve_patches = function
    | [] -> Ok ()
    | (idx, name) :: rest -> (
        match List.assoc_opt name st.fn_addr with
        | None -> Error ("call to undefined function '" ^ name ^ "'")
        | Some addr ->
            patch st idx addr;
            resolve_patches rest)
  in
  resolve_patches st.patches >>= fun () ->
  Ok
    { Ir.code = st.code;
      fn_addr = List.rev st.fn_addr;
      fn_arity = List.rev st.fn_arity;
      scalar_slots_used = st.alloc.Ir.next_scalar;
      array_bases = List.rev st.alloc.Ir.array_bases }
