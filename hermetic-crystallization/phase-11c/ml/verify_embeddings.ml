(* verify_embeddings.ml -- Phase 11c verification driver.
   Recomputes, in OCaml, the Gram matrix, QR and SVD residuals, singular
   values, spectral entropy and Boolean co-occurrence matrices for the 18
   reproducible GLPD matrices and the 4 SNAP-OS vectors, and checks them
   against (a) the values stored in glpd/source/*.json and
   (b) the Python-produced results/recomputed.jsonl (read, never executed).
   Exit 0 iff every check passes. Writes receipts/verify-ocaml.json.
   AGPL-3.0-only. *)

open Tensor
open Geometry

(* ---------- minimal JSON parser ---------- *)
type json =
  | JNull | JBool of bool | JNum of float | JStr of string
  | JArr of json list | JObj of (string * json) list

let parse_json (s : string) : json =
  let len = String.length s in
  let pos = ref 0 in
  let skip () =
    while !pos < len && (let c = s.[!pos] in c = ' ' || c = '\t' || c = '\n' || c = '\r') do
      incr pos
    done
  in
  let expect c =
    skip ();
    if !pos >= len || s.[!pos] <> c then failwith ("expected " ^ String.make 1 c);
    incr pos
  in
  let rec parse_value () : json =
    skip ();
    if !pos >= len then failwith "unexpected end of JSON";
    match s.[!pos] with
    | '{' -> parse_obj ()
    | '[' -> parse_arr ()
    | '"' -> JStr (parse_string ())
    | 't' -> parse_lit "true" (JBool true)
    | 'f' -> parse_lit "false" (JBool false)
    | 'n' -> parse_lit "null" JNull
    | _ -> parse_num ()
  and parse_lit lit v =
    let n = String.length lit in
    if !pos + n > len || String.sub s !pos n <> lit then failwith ("bad literal " ^ lit);
    pos := !pos + n; v
  and parse_num () : json =
    let start = !pos in
    while !pos < len && (let c = s.[!pos] in
      (c >= '0' && c <= '9') || c = '-' || c = '+' || c = '.' || c = 'e' || c = 'E') do
      incr pos
    done;
    JNum (float_of_string (String.sub s start (!pos - start)))
  and parse_string () : string =
    expect '"';
    let buf = Buffer.create 32 in
    let rec loop () =
      if !pos >= len then failwith "unterminated string";
      let c = s.[!pos] in
      incr pos;
      match c with
      | '"' -> Buffer.contents buf
      | '\\' ->
          if !pos >= len then failwith "bad escape";
          let e = s.[!pos] in incr pos;
          (match e with
           | '"' -> Buffer.add_char buf '"'
           | '\\' -> Buffer.add_char buf '\\'
           | '/' -> Buffer.add_char buf '/'
           | 'b' -> Buffer.add_char buf '\b'
           | 'f' -> Buffer.add_char buf '\012'
           | 'n' -> Buffer.add_char buf '\n'
           | 'r' -> Buffer.add_char buf '\r'
           | 't' -> Buffer.add_char buf '\t'
           | 'u' ->
               if !pos + 4 > len then failwith "bad \\u";
               let hex = String.sub s !pos 4 in pos := !pos + 4;
               let cp = int_of_string ("0x" ^ hex) in
               (* BMP code point -> UTF-8 *)
               if cp < 0x80 then Buffer.add_char buf (Char.chr cp)
               else if cp < 0x800 then begin
                 Buffer.add_char buf (Char.chr (0xC0 lor (cp lsr 6)));
                 Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F)))
               end else begin
                 Buffer.add_char buf (Char.chr (0xE0 lor (cp lsr 12)));
                 Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 6) land 0x3F)));
                 Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F)))
               end
           | _ -> failwith "bad escape");
          loop ()
      | _ -> Buffer.add_char buf c; loop ()
    in
    loop ()
  and parse_arr () : json =
    expect '['; skip ();
    let items = ref [] in
    if !pos < len && s.[!pos] = ']' then (incr pos; JArr [])
    else begin
      let rec loop () =
        let v = parse_value () in
        items := v :: !items;
        skip ();
        if !pos < len && s.[!pos] = ',' then (incr pos; loop ())
        else (expect ']')
      in
      loop (); JArr (List.rev !items)
    end
  and parse_obj () : json =
    expect '{'; skip ();
    let items = ref [] in
    if !pos < len && s.[!pos] = '}' then (incr pos; JObj [])
    else begin
      let rec loop () =
        skip ();
        let k = parse_string () in
        expect ':';
        let v = parse_value () in
        items := (k, v) :: !items;
        skip ();
        if !pos < len && s.[!pos] = ',' then (incr pos; loop ())
        else (expect '}')
      in
      loop (); JObj (List.rev !items)
    end
  in
  let v = parse_value () in
  skip ();
  if !pos <> len then failwith "trailing characters after JSON";
  v

let obj_get (j : json) (k : string) : json =
  match j with
  | JObj items -> (try List.assoc k items with Not_found -> failwith ("missing key " ^ k))
  | _ -> failwith "not an object"

let as_num = function JNum x -> x | _ -> failwith "not a number"
let as_str = function JStr s -> s | _ -> failwith "not a string"
let as_arr = function JArr xs -> xs | _ -> failwith "not an array"
let as_int j = int_of_float (as_num j)

let mat_of_json (j : json) : mat =
  of_list (List.map (fun row -> List.map as_num (as_arr row)) (as_arr j))

let vec_of_json (j : json) : float array =
  Array.of_list (List.map as_num (as_arr j))

let intmat_of_json (j : json) : int array array =
  Array.of_list (List.map (fun row ->
    Array.of_list (List.map as_int (as_arr row))) (as_arr j))

let read_file (path : string) : string =
  let ic = open_in path in
  let n = in_channel_length ic in
  let s = really_input_string ic n in
  close_in ic; s

(* ---------- checks ---------- *)
let atol = 1e-10
let close_enough (a : float) (b : float) : bool = abs_float (a -. b) <= atol

let failures = ref 0
let checks = ref 0
let check (label : string) (ok : bool) : unit =
  incr checks;
  if not ok then begin incr failures; Printf.printf "  FAIL %s\n%!" label end

let check_matrix (label : string) (calc : mat) (stored : mat) : unit =
  check (label ^ " (max|diff|=" ^
         Printf.sprintf "%.3g" (max_abs_diff calc stored) ^ ")")
    (allclose calc stored atol)

let check_vec (label : string) (calc : float array) (stored : float array) : unit =
  let ok = Array.length calc = Array.length stored &&
    (let good = ref true in
     for i = 0 to Array.length calc - 1 do
       if not (close_enough calc.(i) stored.(i)) then good := false
     done; !good) in
  check label ok

let check_residual (label : string) (calc : float) (stored : float) : unit =
  (* residuals are ~1e-16; require the recomputation to be tiny and close *)
  check (label ^ Printf.sprintf " calc=%.3g stored=%.3g" calc stored)
    (calc < 1e-12 && abs_float (calc -. stored) < 1e-12)

let bool_thresholds = [| 0.25; 0.5; 0.75 |]

let verify_glpd (m : json) (recomputed : (string * json) list) : unit =
  let name = as_str (obj_get m "name") in
  let scale = as_str (obj_get m "scale") in
  let label = name ^ " " ^ scale in
  let z = mat_of_json (obj_get m "Z") in
  let g_stored = mat_of_json (obj_get m "G") in
  let s_stored = vec_of_json (obj_get m "singular_values") in
  let h_stored = as_num (obj_get m "entropy_H_bits") in
  Printf.printf "GLPD %s\n%!" label;
  (* Gram *)
  check_matrix ("  gram") (gram z) g_stored;
  (* SVD *)
  let (_u, s_calc, _v) = svd z in
  check_vec "  singular values" s_calc s_stored;
  check_residual "  svd residual" (svd_residual z)
    (as_num (obj_get (List.assoc (name ^ "|" ^ scale) recomputed) "svd_residual"));
  (* QR *)
  check_residual "  qr residual" (qr_residual z)
    (as_num (obj_get (List.assoc (name ^ "|" ^ scale) recomputed) "qr_residual"));
  (* entropy *)
  let h_calc = entropy_bits s_calc in
  check (Printf.sprintf "  entropy calc=%.15g stored=%.15g" h_calc h_stored)
    (close_enough h_calc h_stored);
  let rec_row = List.assoc (name ^ "|" ^ scale) recomputed in
  check "  entropy vs recomputed.jsonl"
    (close_enough h_calc (as_num (obj_get rec_row "entropy")));
  check "  recomputed gram_matches"
    (match obj_get rec_row "gram_matches" with JBool b -> b | _ -> false);
  (* Boolean, three thresholds, against recomputed.jsonl C and reference *)
  let bools = as_arr (obj_get rec_row "boolean") in
  for t = 0 to 2 do
    let thr = bool_thresholds.(t) in
    let b = boolean_of z thr in
    let c_calc = cooccurrence b in
    let c_ref = cooccurrence_reference b in
    let brow = List.nth bools t in
    let c_stored = intmat_of_json (obj_get brow "C") in
    let dens_stored = as_num (obj_get brow "density") in
    let ref_eq = match obj_get brow "reference_equal" with JBool x -> x | _ -> false in
    check (Printf.sprintf "  boolean thr=%.2f C==stored" thr) (boolean_equal c_calc c_stored);
    check (Printf.sprintf "  boolean thr=%.2f C==reference" thr) (boolean_equal c_calc c_ref);
    check (Printf.sprintf "  boolean thr=%.2f density" thr)
      (close_enough (boolean_density b) dens_stored);
    check (Printf.sprintf "  boolean thr=%.2f reference_equal" thr) ref_eq
  done

let verify_snap (m : json) : unit =
  let res = as_str (obj_get m "resolution") in
  let label = "I4-SNAP-OS " ^ res in
  let z = mat_of_json (obj_get m "Z") in
  let g_stored = mat_of_json (obj_get m "G") in
  let s_stored = vec_of_json (obj_get m "S") in
  let e_stored = vec_of_json (obj_get m "E") in
  let h_stored = as_num (obj_get m "H_bits") in
  let b_stored = intmat_of_json (obj_get m "B") in
  let c_stored = intmat_of_json (obj_get m "C") in
  let qr_stored = as_num (obj_get m "qr_residual") in
  Printf.printf "SNAP-OS %s\n%!" label;
  check_matrix "  gram" (gram z) g_stored;
  let (_u, s_calc, _v) = svd z in
  check_vec "  singular values" s_calc s_stored;
  check_vec "  energy" (energy s_calc) e_stored;
  check (Printf.sprintf "  entropy calc=%.15g stored=%.15g"
           (entropy_bits s_calc) h_stored)
    (close_enough (entropy_bits s_calc) h_stored);
  check_residual "  qr residual" (qr_residual z) qr_stored;
  check "  svd residual < 1e-12"
    (svd_residual z < 1e-12);
  let b_calc = boolean_of z 0.5 in
  check "  boolean B (thr 0.5) == stored" (boolean_equal b_calc b_stored);
  check "  boolean C == stored" (boolean_equal (cooccurrence b_calc) c_stored);
  check "  boolean C == reference"
    (boolean_equal (cooccurrence b_calc) (cooccurrence_reference b_calc))

let () =
  let root = Sys.getenv "HOME" ^
    "/workspace/.scratch/hermetic-crystallization/phase-11c" in
  let src = Sys.getenv "HOME" ^
    "/workspace/.scratch/glpd-i4/glpd-i4-snap-os/glpd-i4" in
  (* recomputed.jsonl: index by "name|scale" *)
  let recomputed = ref [] in
  let rec_text = read_file (src ^ "/results/recomputed.jsonl") in
  List.iter (fun line ->
    if String.length (String.trim line) > 0 then begin
      let row = parse_json line in
      if as_str (obj_get row "status") = "RECOMPUTED" then
        recomputed := (as_str (obj_get row "source") ^ "|" ^
                       as_str (obj_get row "scale"), row) :: !recomputed
    end
  ) (String.split_on_char '\n' rec_text);
  let glpd = parse_json (read_file (root ^ "/glpd/source/glpd-matrices.json")) in
  let glpd_mats = as_arr (obj_get glpd "matrices") in
  List.iter (fun m -> verify_glpd m !recomputed) glpd_mats;
  let snap = parse_json (read_file (root ^ "/glpd/source/snap-os-matrices.json")) in
  let snap_mats = as_arr (obj_get snap "matrices") in
  List.iter verify_snap snap_mats;
  Printf.printf "\nchecks=%d failures=%d\n%!" !checks !failures;
  let receipt =
    Printf.sprintf
      "{\"phase\":\"11c\",\"tool\":\"ml/verify_embeddings.ml\",\"checks\":%d,\"failures\":%d,\"glpd_matrices\":%d,\"snap_os_matrices\":%d,\"atol\":1e-10,\"verdict\":\"%s\"}\n"
      !checks !failures (List.length glpd_mats) (List.length snap_mats)
      (if !failures = 0 then "PASS" else "FAIL")
  in
  let oc = open_out (root ^ "/receipts/verify-ocaml.json") in
  output_string oc receipt; close_out oc;
  if !failures > 0 then exit 1
