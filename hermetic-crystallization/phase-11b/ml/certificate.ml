(* Phase 11.B — ML compiler: admission certificates. *)
(* SPDX-License-Identifier: AGPL-3.0-only *)
(*
   A Checked.t is an admitted compiler artifact. Its type is
   abstract: a raw instruction list can never be confused with one,
   and the only constructor is Checked.admit, which runs every gate
   in order (parse, normalize, type-check, annotate, lower, IR
   checks, obligation generation). Nothing outside this module can
   forge a Checked.t, and nothing inside it can produce one without
   the gates passing.

   verify is translation validation: it re-runs the whole pipeline
   on the stored source and requires the resulting instruction list
   to be identical to the admitted one, and every ByConstruction
   obligation to be Discharged.
*)

let ( >>= ) r f = match r with Ok x -> f x | Error _ as e -> e

(* FNV-1a 64-bit, for source hashes. Int64.mul wraps mod 2^64,
   which is exactly the FNV-1a arithmetic. *)
let fnv1a_hex (s : string) : string =
  let h = ref 0xcbf29ce484222325L in
  String.iter
    (fun c ->
      h :=
        Int64.mul
          (Int64.logxor !h (Int64.of_int (Char.code c)))
          1099511628211L)
    s;
  Printf.sprintf "%016Lx" !h

module Checked : sig
  type t

  val code : t -> Ast.instr list
  val fn_addr : t -> (string * int) list
  val disassembly : t -> string

  (* The only constructor. Runs every gate; on any failure returns
     the first error and produces no artifact. *)
  val admit :
    source:string ->
    string ->
    (t * Obligations.obligation list * Effects.analysis, string) result
end = struct
  type t = { code : Ast.instr list; fn_addr : (string * int) list }

  let code c = c.code
  let fn_addr c = c.fn_addr
  let disassembly c = Ast.disassemble c.code

  let admit ~source src_text =
    Ast.parse_program src_text >>= fun prog ->
    let prog = Normalize.normalize_program prog in
    Types.check_program prog >>= fun _ ->
    Ir.of_program prog >>= fun tprog ->
    Lowering.lower tprog >>= fun ir ->
    Ir.check_ir ir >>= fun analysis ->
    let obls = Obligations.generate tprog analysis source in
    Ok ({ code = ir.Ir.code; fn_addr = ir.Ir.fn_addr }, obls, analysis)
end

type certificate = {
  source : string;
  source_text : string;
  source_hash : string;
  checked : Checked.t;
  obligations : Obligations.obligation list;
  analysis : Effects.analysis;
}

let admit ~(source : string) (src_text : string)
    : (certificate, string) result =
  Checked.admit ~source src_text >>= fun (checked, obls, analysis) ->
  Ok
    { source;
      source_text = src_text;
      source_hash = fnv1a_hex src_text;
      checked;
      obligations = obls;
      analysis }

(* Translation validation: re-run the pipeline and require the
   identical instruction list, and every ByConstruction obligation
   Discharged. A mismatch is a compiler inconsistency, not a pass. *)
let verify (cert : certificate) : (unit, string) result =
  Checked.admit ~source:cert.source cert.source_text >>= fun (checked, _, _) ->
  if Checked.code checked <> Checked.code cert.checked then
    Error "translation validation failed: re-compilation differs"
  else
    let bad =
      List.find_opt
        (fun o ->
          o.Obligations.evidence = Obligations.ByConstruction
          && o.Obligations.status <> "Discharged"
          && not
               (let prefix = "Discharged" in
                String.length o.Obligations.status >= String.length prefix
                && String.sub o.Obligations.status 0 (String.length prefix)
                     = prefix))
        cert.obligations
    in
    match bad with
    | Some o ->
        Error
          ("ByConstruction obligation not discharged: " ^ o.Obligations.id)
    | None -> Ok ()

let serialize (cert : certificate) : string =
  let buf = Buffer.create 1024 in
  let line s =
    Buffer.add_string buf s;
    Buffer.add_char buf '\n'
  in
  line "PHASE-11B CERTIFICATE";
  line ("source: " ^ cert.source);
  line ("source_hash (fnv1a): " ^ cert.source_hash);
  line
    ("instructions: "
    ^ string_of_int (List.length (Checked.code cert.checked)));
  line ("max_stack_depth: " ^ string_of_int cert.analysis.Effects.max_depth);
  line
    ("unreachable: "
    ^ (match cert.analysis.Effects.unreachable with
       | [] -> "none"
       | pcs -> String.concat "," (List.map string_of_int pcs)));
  line "disassembly:";
  Buffer.add_string buf (Checked.disassembly cert.checked);
  line "obligations:";
  List.iter
    (fun o -> line (Obligations.obligation_to_string o))
    cert.obligations;
  Buffer.contents buf
