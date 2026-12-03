(* Phase 11.B — ML compiler: proof-obligation generation. *)
(* SPDX-License-Identifier: AGPL-3.0-only *)
(*
   Every obligation carries its exact proposition, source path,
   dependencies, evidence class, acceptance criteria, and current
   verdict (charter section 12). Every obligation names the
   source line of the site it covers (PH11B-ML-002, discharged).
   Evidence classes:
     - ByConstruction: discharged by a compiler gate that ran
       (type checker, stack analysis, arity checks).
     - NeedsCoq: the proposition is a Coq obligation; it is open
       until the corresponding theory is kernel-checked. On this
       host coqc 8.18.0 is unavailable, so these are UNRESOLVED
       with the exact reason, not discharged.
     - NeedsRuntime: the proposition is established only by running
       the machine (termination within the step limit).
   Obligation IDs use the PH11B-OBL namespace. Site numbers are
   assigned in source order; a site is identified by its source
   text and its source line.
*)

type evidence_class = ByConstruction | NeedsCoq | NeedsRuntime

type obligation = {
  id : string;
  proposition : string;
  source : string;
  dependencies : string list;
  evidence : evidence_class;
  status : string;
}

let evidence_name = function
  | ByConstruction -> "ByConstruction"
  | NeedsCoq -> "NeedsCoq"
  | NeedsRuntime -> "NeedsRuntime"

let obligation_to_string o =
  Printf.sprintf
    "{\"id\":%S,\"proposition\":%S,\"source\":%S,\"dependencies\":[%s],\"evidence\":%S,\"status\":%S}"
    o.id o.proposition o.source
    (String.concat "," (List.map (Printf.sprintf "%S") o.dependencies))
    (evidence_name o.evidence)
    o.status

(* Source text of a typed expression (for obligation propositions).
   Mirrors Ast.expr_to_string over the typed nodes. *)
let rec texpr_to_string (e : Ir.texpr) : string =
  match e.Ir.node with
  | Ir.TInt n -> Int64.to_string n
  | Ir.TVar x -> x
  | Ir.TNeg e1 -> "(- " ^ texpr_to_string e1 ^ ")"
  | Ir.TBin (op, a, b) ->
      "(" ^ Ast.binop_name op ^ " " ^ texpr_to_string a ^ " "
      ^ texpr_to_string b ^ ")"
  | Ir.TArr es -> "[" ^ String.concat " " (List.map texpr_to_string es) ^ "]"
  | Ir.TIndex (a, i) ->
      "(index " ^ texpr_to_string a ^ " " ^ texpr_to_string i ^ ")"
  | Ir.TLen e1 -> "(len " ^ texpr_to_string e1 ^ ")"
  | Ir.TSum e1 -> "(sum " ^ texpr_to_string e1 ^ ")"
  | Ir.TCall (f, args) ->
      "(" ^ f ^ " " ^ String.concat " " (List.map texpr_to_string args) ^ ")"

(* Walk the typed program and generate one obligation per failure
   site, plus the structural obligations. [source] is the path of
   the source file the program came from (or "<stdin>"). *)
let generate (prog : Ir.tprogram) (analysis : Effects.analysis)
    (source : string) : obligation list =
  let counter = ref 0 in
  let next_id prefix =
    counter := !counter + 1;
    Printf.sprintf "PH11B-OBL-%s-%03d" prefix !counter
  in
  let obls = ref [] in
  let add o = obls := o :: !obls in
  add
    { id = "PH11B-OBL-TYPE-000";
      proposition = "The program type-checks under Types.check_program";
      source;
      dependencies = [ "ml/types.ml" ];
      evidence = ByConstruction;
      status = "Discharged" };
  add
    { id = "PH11B-OBL-STACK-000";
      proposition =
        Printf.sprintf
          "The lowered code is stack-safe: max depth %d <= 1024, no \
           underflow on any path, balanced at every pc"
          analysis.Effects.max_depth;
      source;
      dependencies = [ "ml/effects.ml"; "ml/ir.ml" ];
      evidence = ByConstruction;
      status =
        (match analysis.Effects.unreachable with
         | [] -> "Discharged"
         | pcs ->
             "Discharged with unreachable pcs: "
             ^ String.concat "," (List.map string_of_int pcs)) };
  let rec expr_obls (e : Ir.texpr) =
    match e.Ir.node with
    | Ir.TBin (op, a, b) ->
        expr_obls a;
        expr_obls b;
        let prop =
          match op with
          | Ast.Add | Ast.Sub | Ast.Mul ->
              Printf.sprintf
                "The operation %s stays within int64 bounds (line %d)"
                (texpr_to_string e) e.Ir.line
          | Ast.Div | Ast.Mod ->
              Printf.sprintf
                "In %s the divisor is nonzero and the operation is not \
                 INT64_MIN / -1 (line %d)"
                (texpr_to_string e) e.Ir.line
          | _ ->
              Printf.sprintf "The comparison %s is total on int64 (line %d)"
                (texpr_to_string e) e.Ir.line
        in
        add
          { id = next_id "ARITH";
            proposition = prop;
            source;
            dependencies =
              [ "coq/Int64Semantics.v"; "coq/CompilerCorrectness.v" ];
            evidence = NeedsCoq;
            status = "Unresolved: requires the corresponding Coq proof" }
    | Ir.TNeg e1 ->
        expr_obls e1;
        add
          { id = next_id "ARITH";
            proposition =
              Printf.sprintf
                "In %s negation is not applied to INT64_MIN (line %d)"
                (texpr_to_string e) e.Ir.line;
            source;
            dependencies = [ "coq/Int64Semantics.v" ];
            evidence = NeedsCoq;
            status = "Unresolved: requires the corresponding Coq proof" }
    | Ir.TIndex (a, i) ->
        expr_obls a;
        expr_obls i;
        add
          { id = next_id "BOUNDS";
            proposition =
              Printf.sprintf
                "In %s the array index is within [0, len) (line %d)"
                (texpr_to_string e) e.Ir.line;
            source;
            dependencies = [ "coq/OperationalSemantics.v" ];
            evidence = NeedsCoq;
            status = "Unresolved: requires the corresponding Coq proof" }
    | Ir.TSum e1 ->
        expr_obls e1;
        add
          { id = next_id "ARITH";
            proposition =
              Printf.sprintf
                "In %s the sum accumulation stays within int64 bounds \
                 (line %d)"
                (texpr_to_string e) e.Ir.line;
            source;
            dependencies = [ "coq/Int64Semantics.v" ];
            evidence = NeedsCoq;
            status = "Unresolved: requires the corresponding Coq proof" }
    | Ir.TArr es -> List.iter expr_obls es
    | Ir.TCall (_, args) ->
        List.iter expr_obls args;
        add
          { id = next_id "CALL";
            proposition =
              Printf.sprintf
                "The call at line %d has matching arity and a non-recursive callee"
                e.Ir.line;
            source;
            dependencies = [ "ml/types.ml"; "ml/lowering.ml" ];
            evidence = ByConstruction;
            status = "Discharged" }
    | Ir.TInt _ | Ir.TVar _ | Ir.TLen _ -> ()
  in
  let stmt_obls = function
    | Ir.TLet (_, e) | Ir.TAssign (_, e) | Ir.TPrint e | Ir.TReturn e ->
        expr_obls e
  in
  List.iter
    (fun f -> List.iter stmt_obls f.Ir.body)
    prog.Ir.functions;
  List.iter stmt_obls prog.Ir.stmts;
  add
    { id = "PH11B-OBL-TERM-000";
      proposition =
        "The program halts within the P-machine step limit (100000)";
      source;
      dependencies = [ "coq/OperationalSemantics.v" ];
      evidence = NeedsRuntime;
      status = "Unresolved: requires a machine run" };
  List.rev !obls
