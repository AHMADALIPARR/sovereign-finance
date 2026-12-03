(* Phase 11.B extracted-machine driver (test-only, not part of the
   10-file ML compiler tree).
   Usage: extracted_driver <prog.pm>
   - parses the .pm file (one "OP arg" per line, the format
     tests/ml_driver.ml writes),
   - builds the extracted instruction list,
   - runs the EXTRACTED Coq machine (Phase11b.run_default from
     Phase11b.init_state),
   - prints OUTCOME / OUTPUT in exactly the format
     tests/differential.cpp prints, so the harness compares the
     extracted machine against the same .expected files.
   Exit 0 on halt, 1 on failure (same as differential.cpp).
   The extracted Z is Coq's arbitrary-precision inductive type
   (Z0 | Zpos of positive | Zneg of positive), so the driver
   converts int64 <-> Z explicitly, including INT64_MIN, which
   has no positive negation. *)

let read_file path =
  let ic = open_in path in
  let n = in_channel_length ic in
  let s = really_input_string ic n in
  close_in ic;
  s

(* 2^k as a positive. *)
let rec pow2_pos k = if k = 0 then Phase11b.XH else Phase11b.XO (pow2_pos (k - 1))

let rec pos_of_int64 n =
  (* n > 0 *)
  if n = 1L then Phase11b.XH
  else if Int64.logand n 1L = 1L then Phase11b.XI (pos_of_int64 (Int64.div n 2L))
  else Phase11b.XO (pos_of_int64 (Int64.div n 2L))

let z_of_int64 n =
  if n = 0L then Phase11b.Z0
  else if n = Int64.min_int then Phase11b.Zneg (pow2_pos 63)
  else if n > 0L then Phase11b.Zpos (pos_of_int64 n)
  else Phase11b.Zneg (pos_of_int64 (Int64.neg n))

let rec int64_of_pos = function
  | Phase11b.XH -> 1L
  | Phase11b.XO p -> Int64.mul 2L (int64_of_pos p)
  | Phase11b.XI p -> Int64.add 1L (Int64.mul 2L (int64_of_pos p))

let int64_of_z = function
  | Phase11b.Z0 -> 0L
  | Phase11b.Zpos p -> int64_of_pos p
  | Phase11b.Zneg p ->
      if p = pow2_pos 63 then Int64.min_int else Int64.neg (int64_of_pos p)

let fail_name : Phase11b.fail -> string = function
  | Phase11b.FNone -> "None"
  | Phase11b.FStackUnderflow -> "StackUnderflow"
  | Phase11b.FStackOverflow -> "StackOverflow"
  | Phase11b.FDivByZero -> "DivByZero"
  | Phase11b.FBadAddress -> "BadAddress"
  | Phase11b.FBadJump -> "BadJump"
  | Phase11b.FCallUnderflow -> "CallUnderflow"
  | Phase11b.FStepLimit -> "StepLimit"
  | Phase11b.FNotHalted -> "NotHalted"
  | Phase11b.FArithOverflow -> "ArithOverflow"

let instr_of_line line =
  let parts =
    String.split_on_char ' ' line |> List.filter (fun s -> s <> "")
  in
  match parts with
  | [] -> None
  | name :: rest ->
      let arg = match rest with [] -> 0L | a :: _ -> Int64.of_string a in
      let z = z_of_int64 arg in
      let i : Phase11b.instr =
        match name with
        | "LIT" -> Phase11b.LIT z
        | "LOD" -> Phase11b.LOD z
        | "STO" -> Phase11b.STO z
        | "ADD" -> Phase11b.ADD
        | "SUB" -> Phase11b.SUB
        | "MUL" -> Phase11b.MUL
        | "DIV" -> Phase11b.DIV
        | "MOD" -> Phase11b.MOD
        | "NEG" -> Phase11b.NEG
        | "EQ" -> Phase11b.EQ
        | "NE" -> Phase11b.NE
        | "LT" -> Phase11b.LT
        | "LE" -> Phase11b.LE
        | "GT" -> Phase11b.GT
        | "GE" -> Phase11b.GE
        | "JMP" -> Phase11b.JMP z
        | "JZ" -> Phase11b.JZ z
        | "CALL" -> Phase11b.CALL z
        | "RET" -> Phase11b.RET
        | "HALT" -> Phase11b.HALT
        | "PRINT" -> Phase11b.PRINT
        | "DUP" -> Phase11b.DUP
        | "DROP" -> Phase11b.DROP
        | "SWAP" -> Phase11b.SWAP
        | "ALOAD" -> Phase11b.ALOAD
        | "ASTORE" -> Phase11b.ASTORE
        | "ALEN" -> Phase11b.ALEN
        | _ ->
            Printf.eprintf "parse error: unknown op %s\n" name;
            exit 2
      in
      Some i

(* The extracted list type is Coq's (Nil | Cons of 'a * 'a list),
   not OCaml's built-in list. Convert both ways at the boundary. *)
let rec to_coq_list = function
  | [] -> Phase11b.Nil
  | x :: rest -> Phase11b.Cons (x, to_coq_list rest)

let rec of_coq_list = function
  | Phase11b.Nil -> []
  | Phase11b.Cons (x, rest) -> x :: of_coq_list rest

let () =
  if Array.length Sys.argv <> 2 then begin
    Printf.eprintf "usage: extracted_driver <prog.pm>\n";
    exit 2
  end;
  let text = read_file Sys.argv.(1) in
  let prog =
    String.split_on_char '\n' text
    |> List.filter_map instr_of_line
    |> to_coq_list
  in
  let final = Phase11b.run_default prog Phase11b.init_state in
  match Phase11b.outcome_of final with
  | Phase11b.OHalted ->
      print_string "OUTCOME ok\nOUTPUT";
      List.iter
        (fun v -> Printf.printf " %Ld" (int64_of_z v))
        (of_coq_list final.Phase11b.st_out);
      print_char '\n';
      exit 0
  | Phase11b.OFailed f ->
      Printf.printf "OUTCOME FAIL:%s\n" (fail_name f);
      exit 1
  | Phase11b.OStepLimit ->
      print_string "OUTCOME FAIL:StepLimit\n";
      exit 1
