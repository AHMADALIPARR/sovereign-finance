(* Phase 11.B differential-harness driver (test-only, not part of the
   10-file ML compiler tree).
   Usage: ml_driver <source.ml> <out.pm>
   - admits the source through the full Certificate pipeline
     (parse, normalize, typecheck, IR, lower, check_ir, obligations),
   - re-verifies by translation validation (recompile-and-compare),
   - writes the admitted instruction list to <out.pm>, one "OP arg"
     per line, op names matching hermetic::op_name in pmachine.hpp,
   - prints the certificate serialization to stdout.
   Exit 0 on admit+verify; exit 1 with the error on stderr otherwise.
   The .pm file is the input to tests/differential.cpp, which runs it
   on the real C++ P-machine. *)

let read_file path =
  let ic = open_in path in
  let n = in_channel_length ic in
  let s = really_input_string ic n in
  close_in ic;
  s

let write_pm path code =
  let oc = open_out path in
  List.iter
    (fun i ->
      Printf.fprintf oc "%s %Ld\n" (Ast.op_name i.Ast.op) i.Ast.arg)
    code;
  close_out oc

let () =
  if Array.length Sys.argv <> 3 then begin
    Printf.eprintf "usage: ml_driver <source> <out.pm>\n";
    exit 2
  end;
  let src_path = Sys.argv.(1) in
  let pm_path = Sys.argv.(2) in
  let src_text = read_file src_path in
  match Certificate.admit ~source:src_path src_text with
  | Error e ->
      Printf.eprintf "ADMIT FAILED: %s\n" e;
      exit 1
  | Ok cert -> (
      match Certificate.verify cert with
      | Error e ->
          Printf.eprintf "VERIFY FAILED: %s\n" e;
          exit 1
      | Ok () ->
          write_pm pm_path (Certificate.Checked.code cert.Certificate.checked);
          print_string (Certificate.serialize cert);
          print_endline "VERIFY: OK";
          exit 0)
