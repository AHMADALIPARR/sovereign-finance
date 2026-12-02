(* embedding_ir.ml -- Phase 11c: the proof-carrying embedding record.
   The type is the specification: an embedding carries its domain, its
   coordinates as int64, the SHA-256 of its source and of its vector, its
   provenance, and an optional certificate. Coordinates are the IEEE-754
   binary64 bit patterns of the source doubles (lossless); the vector hash
   is SHA-256 over the concatenated little-endian int64 encodings.
   AGPL-3.0-only. *)

type domain =
  | Visual
  | Symbolic
  | Mathematical
  | Financial
  | Temporal

type provenance =
  | DeterministicFeature of string
  | NeuralModel of string * string
  | ImportedUnverified
  | CalibrationFixture

type verdict =
  | Admit
  | Reject
  | Unresolved

type embedding = {
  id            : string;
  domain        : domain;
  dimensions    : int;
  coordinates   : int64 array;
  source_sha256 : string;
  vector_sha256 : string;
  provenance    : provenance;
  certificate   : string option;
}

(* ---------- SHA-256 (pure OCaml, FIPS 180-4) ---------- *)
module Sha256 = struct
  let rotr (x : int32) (n : int) : int32 =
    Int32.logor (Int32.shift_right_logical x n) (Int32.shift_left x (32 - n))

  let k : int32 array = [|
    0x428a2f98l; 0x71374491l; 0xb5c0fbcfl; 0xe9b5dba5l;
    0x3956c25bl; 0x59f111f1l; 0x923f82a4l; 0xab1c5ed5l;
    0xd807aa98l; 0x12835b01l; 0x243185bel; 0x550c7dc3l;
    0x72be5d74l; 0x80deb1fel; 0x9bdc06a7l; 0xc19bf174l;
    0xe49b69c1l; 0xefbe4786l; 0x0fc19dc6l; 0x240ca1ccl;
    0x2de92c6fl; 0x4a7484aal; 0x5cb0a9dcl; 0x76f988dal;
    0x983e5152l; 0xa831c66dl; 0xb00327c8l; 0xbf597fc7l;
    0xc6e00bf3l; 0xd5a79147l; 0x06ca6351l; 0x14292967l;
    0x27b70a85l; 0x2e1b2138l; 0x4d2c6dfcl; 0x53380d13l;
    0x650a7354l; 0x766a0abbl; 0x81c2c92el; 0x92722c85l;
    0xa2bfe8a1l; 0xa81a664bl; 0xc24b8b70l; 0xc76c51a3l;
    0xd192e819l; 0xd6990624l; 0xf40e3585l; 0x106aa070l;
    0x19a4c116l; 0x1e376c08l; 0x2748774cl; 0x34b0bcb5l;
    0x391c0cb3l; 0x4ed8aa4al; 0x5b9cca4fl; 0x682e6ff3l;
    0x748f82eel; 0x78a5636fl; 0x84c87814l; 0x8cc70208l;
    0x90befffal; 0xa4506cebl; 0xbef9a3f7l; 0xc67178f2l
  |]

  let h0 : int32 array = [|
    0x6a09e667l; 0xbb67ae85l; 0x3c6ef372l; 0xa54ff53al;
    0x510e527fl; 0x9b05688cl; 0x1f83d9abl; 0x5be0cd19l
  |]

  let compress (h : int32 array) (block : bytes) (off : int) : unit =
    let w = Array.make 64 0l in
    for i = 0 to 15 do
      let b0 = Int32.of_int (Char.code (Bytes.get block (off + 4 * i))) in
      let b1 = Int32.of_int (Char.code (Bytes.get block (off + 4 * i + 1))) in
      let b2 = Int32.of_int (Char.code (Bytes.get block (off + 4 * i + 2))) in
      let b3 = Int32.of_int (Char.code (Bytes.get block (off + 4 * i + 3))) in
      w.(i) <- Int32.logor (Int32.shift_left b0 24)
        (Int32.logor (Int32.shift_left b1 16)
          (Int32.logor (Int32.shift_left b2 8) b3))
    done;
    for i = 16 to 63 do
      let s0 = Int32.logxor (Int32.logxor (rotr w.(i - 15) 7) (rotr w.(i - 15) 18))
        (Int32.shift_right_logical w.(i - 15) 3) in
      let s1 = Int32.logxor (Int32.logxor (rotr w.(i - 2) 17) (rotr w.(i - 2) 19))
        (Int32.shift_right_logical w.(i - 2) 10) in
      w.(i) <- Int32.add (Int32.add w.(i - 16) s0) (Int32.add w.(i - 7) s1)
    done;
    let (a, b, c, d, e, f, g, hh) =
      ref h.(0), ref h.(1), ref h.(2), ref h.(3),
      ref h.(4), ref h.(5), ref h.(6), ref h.(7) in
    for i = 0 to 63 do
      let s1 = Int32.logxor (Int32.logxor (rotr !e 6) (rotr !e 11)) (rotr !e 25) in
      let ch = Int32.logxor (Int32.logand !e !f)
        (Int32.logand (Int32.lognot !e) !g) in
      let t1 = Int32.add (Int32.add (Int32.add (Int32.add !hh s1) ch) k.(i)) w.(i) in
      let s0 = Int32.logxor (Int32.logxor (rotr !a 2) (rotr !a 13)) (rotr !a 22) in
      let maj = Int32.logxor (Int32.logxor (Int32.logand !a !b) (Int32.logand !a !c))
        (Int32.logand !b !c) in
      let t2 = Int32.add s0 maj in
      hh := !g; g := !f; f := !e;
      e := Int32.add !d t1;
      d := !c; c := !b; b := !a;
      a := Int32.add t1 t2
    done;
    h.(0) <- Int32.add h.(0) !a; h.(1) <- Int32.add h.(1) !b;
    h.(2) <- Int32.add h.(2) !c; h.(3) <- Int32.add h.(3) !d;
    h.(4) <- Int32.add h.(4) !e; h.(5) <- Int32.add h.(5) !f;
    h.(6) <- Int32.add h.(6) !g; h.(7) <- Int32.add h.(7) !hh

  let digest (msg : bytes) : string =
    let mlen = Bytes.length msg in
    let bitlen = Int64.of_int (mlen * 8) in
    (* padded length: multiple of 64, room for 0x80 + 8 length bytes *)
    let plen = ((mlen + 9 + 63) / 64) * 64 in
    let buf = Bytes.make plen '\x00' in
    Bytes.blit msg 0 buf 0 mlen;
    Bytes.set buf mlen '\x80';
    for i = 0 to 7 do
      Bytes.set buf (plen - 8 + i)
        (Char.chr (Int64.to_int (Int64.logand
          (Int64.shift_right_logical bitlen (56 - 8 * i)) 0xffL)))
    done;
    let h = Array.copy h0 in
    let off = ref 0 in
    while !off < plen do
      compress h buf !off;
      off := !off + 64
    done;
    let out = Buffer.create 64 in
    for i = 0 to 7 do
      for j = 0 to 3 do
        let byte = Int32.to_int (Int32.logand
          (Int32.shift_right_logical h.(i) (24 - 8 * j)) 0xffl) in
        Buffer.add_string out (Printf.sprintf "%02x" byte)
      done
    done;
    Buffer.contents out

  let digest_string (s : string) : string = digest (Bytes.of_string s)
end

(* ---------- coordinates: float64 bit pattern -> int64 ---------- *)
let f64_to_i64 (x : float) : int64 = Int64.bits_of_float x
let i64_to_f64 (i : int64) : float = Int64.float_of_bits i

(* vector hash: SHA-256 over concatenated little-endian int64 encodings. *)
let vector_sha256 (coords : int64 array) : string =
  let buf = Bytes.create (Array.length coords * 8) in
  for i = 0 to Array.length coords - 1 do
    let v = coords.(i) in
    for j = 0 to 7 do
      Bytes.set buf (8 * i + j)
        (Char.chr (Int64.to_int (Int64.logand
          (Int64.shift_right_logical v (8 * j)) 0xffL)))
    done
  done;
  Sha256.digest buf

(* ---------- build an embedding from a row-major float matrix ---------- *)
let make_embedding
    ~(id : string) ~(domain : domain) ~(source_sha256 : string)
    ~(provenance : provenance) (z : float array array) : embedding =
  let m = Array.length z in
  let n = if m = 0 then 0 else Array.length z.(0) in
  let coords = Array.make (m * n) 0L in
  for i = 0 to m - 1 do
    for j = 0 to n - 1 do
      coords.(i * n + j) <- f64_to_i64 z.(i).(j)
    done
  done;
  {
    id; domain; dimensions = m * n; coordinates = coords;
    source_sha256; vector_sha256 = vector_sha256 coords;
    provenance; certificate = None;
  }

(* ---------- JSON emission (canonical key order, matching recover.pl) ---------- *)
let domain_to_string = function
  | Visual -> "Visual" | Symbolic -> "Symbolic" | Mathematical -> "Mathematical"
  | Financial -> "Financial" | Temporal -> "Temporal"

let provenance_to_json = function
  | DeterministicFeature s -> Printf.sprintf "{\"DeterministicFeature\":%s}"
      (Printf.sprintf "%S" s)
  | NeuralModel (a, b) -> Printf.sprintf "{\"NeuralModel\":[%s,%s]}"
      (Printf.sprintf "%S" a) (Printf.sprintf "%S" b)
  | ImportedUnverified -> "\"ImportedUnverified\""
  | CalibrationFixture -> "\"CalibrationFixture\""

let to_json (e : embedding) : string =
  let coords = String.concat ","
    (Array.to_list (Array.map Int64.to_string e.coordinates)) in
  Printf.sprintf
    "{\"certificate\":%s,\"coordinates\":[%s],\"dimensions\":%d,\"domain\":%S,\"id\":%S,\"provenance\":%s,\"source_sha256\":%S,\"vector_sha256\":%S}"
    (match e.certificate with None -> "null" | Some c -> Printf.sprintf "%S" c)
    coords e.dimensions (domain_to_string e.domain) e.id
    (provenance_to_json e.provenance)
    e.source_sha256 e.vector_sha256
