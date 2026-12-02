(* test_embedding_ir.ml -- checks for ml/embedding_ir.ml.
   1. SHA-256 against the FIPS 180-4 test vectors ("abc", "").
   2. Int64 bit-pattern round-trip for float64.
   3. vector_sha256 recomputed from the stored coordinates of two
      recovered embedding records must equal the stored vector_sha256
      (the value recover.pl wrote). Exit 0 iff all checks pass.
   AGPL-3.0-only. *)

open Embedding_ir

let failures = ref 0
let check label ok =
  if ok then Printf.printf "PASS %s\n%!" label
  else begin incr failures; Printf.printf "FAIL %s\n%!" label end

let read_file path =
  let ic = open_in path in
  let n = in_channel_length ic in
  let s = really_input_string ic n in
  close_in ic; s

(* extract the integer list inside "coordinates":[...] *)
let extract_coords (text : string) : int64 array =
  let key = "\"coordinates\":[" in
  let klen = String.length key in
  let start = ref (-1) in
  for i = 0 to String.length text - klen do
    if String.sub text i klen = key then start := i + klen
  done;
  if !start < 0 then failwith "no coordinates array";
  let j = ref !start in
  let nums = ref [] in
  while text.[!j] <> ']' do
    (* skip whitespace/comma *)
    while text.[!j] = ' ' || text.[!j] = ',' do incr j done;
    if text.[!j] = ']' then ()
    else begin
      let s = ref !j in
      while text.[!j] <> ',' && text.[!j] <> ']' do incr j done;
      nums := Int64.of_string (String.sub text !s (!j - !s)) :: !nums
    end
  done;
  Array.of_list (List.rev !nums)

let extract_field (text : string) (field : string) : string =
  let key = "\"" ^ field ^ "\":\"" in
  let klen = String.length key in
  let start = ref (-1) in
  for i = 0 to String.length text - klen do
    if String.sub text i klen = key then start := i + klen
  done;
  if !start < 0 then failwith ("no field " ^ field);
  let j = ref !start in
  while text.[!j] <> '"' do incr j done;
  String.sub text !start (!j - !start)

let () =
  let root = Sys.getenv "HOME" ^
    "/workspace/.scratch/hermetic-crystallization/phase-11c" in
  (* 1. SHA-256 test vectors *)
  check "sha256(abc)"
    (Sha256.digest_string "abc" =
     "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad");
  check "sha256(empty)"
    (Sha256.digest_string "" =
     "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855");
  (* 2. bit-pattern round-trip *)
  check "bits_of_float 0.5"
    (f64_to_i64 0.5 = 0x3FE0000000000000L);
  check "float round-trip 0.1"
    (i64_to_f64 (f64_to_i64 0.1) = 0.1);
  (* 3. vector hash vs stored records *)
  let check_record relpath =
    let text = read_file (root ^ "/" ^ relpath) in
    let coords = extract_coords text in
    let stored = extract_field text "vector_sha256" in
    let recomputed = vector_sha256 coords in
    check (relpath ^ " vector_sha256=" ^ recomputed) (recomputed = stored);
    (* and the JSON emission must reproduce the record byte-for-byte
       apart from key order (recover.pl writes canonical sorted keys) *)
    let emb = {
      id = extract_field text "id";
      domain = Visual;
      dimensions = Array.length coords;
      coordinates = coords;
      source_sha256 = extract_field text "source_sha256";
      vector_sha256 = stored;
      provenance = DeterministicFeature (extract_field text "DeterministicFeature");
      certificate = None;
    } in
    let emitted = to_json emb in
    check (relpath ^ " to_json round-trip") (emitted = String.trim text)
  in
  check_record "embeddings/snap-os/I4-SNAP-OS-4x3.json";
  check_record "embeddings/visual/GLPD-IMG_2618.jpeg-4x3.json";
  Printf.printf "failures=%d\n%!" !failures;
  if !failures > 0 then exit 1
