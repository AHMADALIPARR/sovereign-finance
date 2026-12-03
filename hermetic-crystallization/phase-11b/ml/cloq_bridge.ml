(* Phase 11.B — ML compiler: CLOQ numerical certificate bridge. *)
(* SPDX-License-Identifier: AGPL-3.0-only *)
(*
   Connects the ML compiler to the existing CLOQ numerical
   certificate protocol (cloq/, cloq/coq/Cloq.v). Preserved:
     - KSB+ canonical binary representation (20-byte header:
       12-byte magic, 4-byte big-endian payload length, 4-byte
       big-endian CRC-32 of the payload, then the payload);
     - big-endian FP64 words;
     - original numerical request bytes and candidate response bytes;
     - independent exact-integer residual verification;
     - the existing Coq numerical acceptance contracts.
   A dyadic is the exact-rational interface for FP64 values here:
   value = sign * mantissa * 2^exponent, mantissa in [0, 2^53).
   Decoding is exact (mirrors the Coq fp64, which returns the exact
   numerator over 2^1074). The bridge checks EXACT integer residuals
   (b - A*x = 0 over int64, failing closed on overflow). The
   backward-error bound over Z is the Coq side's job
   (coq/CloqBridge.v, mirroring cloq/coq/Cloq.v). Forward-error
   accuracy is never claimed from backward-error bounds alone, and
   numerical certificates never override financial conservation or
   settlement invariants.
*)

let ( >>= ) r f = match r with Ok x -> f x | Error _ as e -> e

(* Convert a checked-arithmetic result (Ast.fail error) to the
   string-error result this module uses everywhere. *)
let of_checked : (int64, Ast.fail) result -> (int64, string) result = function
  | Ok v -> Ok v
  | Error f -> Error (Ast.fail_name f)

(* ---------- Exact dyadic rationals ---------- *)

type dyadic = { sign : int; mantissa : int64; exponent : int }

let two_pow_52 = 4503599627370496L (* 2^52 *)
let two_pow_52_minus_1 = 4503599627370495L (* 2^52 - 1 *)

(* Big-endian fold. For 4-byte chunks the result is a number
   (<= 2^32-1, no wrap). For 8-byte words the result is a bit
   pattern: the value may exceed int64 max, but the wrapping
   arithmetic preserves the pattern, and every later use is
   bitwise. *)
let be (bs : int list) : int64 =
  List.fold_left
    (fun a b -> Int64.add (Int64.mul 256L a) (Int64.of_int b))
    0L bs

let be32_bytes (n : int64) : int list =
  [ Int64.to_int (Int64.logand (Int64.shift_right_logical n 24) 255L);
    Int64.to_int (Int64.logand (Int64.shift_right_logical n 16) 255L);
    Int64.to_int (Int64.logand (Int64.shift_right_logical n 8) 255L);
    Int64.to_int (Int64.logand n 255L) ]

(* Decode one 8-byte big-endian FP64 word into its exact dyadic
   value. NaN and Infinity (exponent 2047) are rejected: they are
   not finite values and have no exact dyadic form. Mirrors the Coq
   fp64 in cloq/coq/Cloq.v. *)
let fp64_decode (bs : int list) : (dyadic, string) result =
  if List.length bs <> 8 then Error "fp64 word must be 8 bytes"
  else
    let w = be bs in
    let e =
      Int64.to_int (Int64.logand (Int64.shift_right_logical w 52) 2047L)
    in
    let m = Int64.logand w two_pow_52_minus_1 in
    let sign = if Int64.shift_right_logical w 63 = 0L then 1 else -1 in
    if e = 2047 then Error "fp64 NaN or Infinity is not a finite value"
    else if e = 0 then Ok { sign; mantissa = m; exponent = -1074 }
    else
      Ok
        { sign;
          mantissa = Int64.add two_pow_52 m;
          exponent = e - 1075 }

(* Encode a normalized dyadic as an 8-byte big-endian FP64 word.
   Accepts only normalized forms (mantissa in [2^52, 2^53) with
   exponent in [-1074, 971], subnormals with exponent -1074 and
   mantissa in [0, 2^52), or zero). Anything else is an explicit
   error, never a silent rounding. *)
let fp64_encode (d : dyadic) : (int list, string) result =
  let word : (int64, string) result =
    if d.mantissa = 0L then
      (* Signed zero. *)
      Ok (if d.sign < 0 then Int64.shift_left 1L 63 else 0L)
    else if d.exponent = -1074 && d.mantissa < two_pow_52 then
      (* Subnormal: exponent field 0, mantissa as-is. *)
      let sign_bit =
        if d.sign < 0 then Int64.shift_left 1L 63 else 0L
      in
      Ok (Int64.logor sign_bit d.mantissa)
    else if d.mantissa >= two_pow_52 && d.mantissa < Int64.mul 2L two_pow_52
    then
      let e = d.exponent + 1075 in
      if e < 1 || e > 2046 then
        Error "dyadic exponent outside the finite FP64 range"
      else
        let sign_bit =
          if d.sign < 0 then Int64.shift_left 1L 63 else 0L
        in
        let exp_bits = Int64.shift_left (Int64.of_int e) 52 in
        let mant_bits = Int64.sub d.mantissa two_pow_52 in
        Ok (Int64.logor sign_bit (Int64.logor exp_bits mant_bits))
    else Error "dyadic is not in normalized FP64 form"
  in
  word >>= fun w ->
  let bytes =
    List.init 8 (fun k ->
        Int64.to_int
          (Int64.logand (Int64.shift_right_logical w (8 * (7 - k))) 255L))
  in
  Ok bytes

(* Normalize an int64 into its exact dyadic form. An integer that
   is not exactly representable as FP64 (a large odd multiple) is
   an explicit error. *)
let int64_to_dyadic (v : int64) : (dyadic, string) result =
  if v = 0L then Ok { sign = 1; mantissa = 0L; exponent = 0 }
  else if v = Int64.min_int then
    (* -2^63 = -(2^52) * 2^11. *)
    Ok { sign = -1; mantissa = two_pow_52; exponent = 11 }
  else
    let sign = if v < 0L then -1 else 1 in
    let m = ref (Int64.abs v) in
    let e = ref 0 in
    while !m < two_pow_52 do
      m := Int64.mul 2L !m;
      e := !e - 1
    done;
    let rec shift_right () =
      if !m >= Int64.mul 2L two_pow_52 then
        if Int64.logand !m 1L = 1L then
          Error "integer not exactly representable as FP64"
        else begin
          m := Int64.div !m 2L;
          e := !e + 1;
          shift_right ()
        end
      else Ok { sign; mantissa = !m; exponent = !e }
    in
    shift_right ()

(* Convert a dyadic to the exact int64 it denotes, or an explicit
   error when it is not an integer or is outside int64 range. *)
let dyadic_to_int64 (d : dyadic) : (int64, string) result =
  if d.mantissa = 0L then Ok 0L
  else if d.sign < 0 && d.mantissa = two_pow_52 && d.exponent = 11 then
    Ok Int64.min_int
  else if d.exponent >= 0 then
    let rec double m k =
      if k = 0 then Ok m
      else
        match Int64_checked.mul m 2L with
        | Ok m' -> double m' (k - 1)
        | Error _ -> Error "dyadic value outside int64 range"
    in
    double d.mantissa d.exponent >>= fun mag ->
    if d.sign < 0 then of_checked (Int64_checked.neg mag)
    else Ok mag
  else
    (* exponent < 0: the mantissa must be divisible by 2^(-exponent). *)
    let rec halve m k =
      if k = 0 then Ok m
      else if Int64.logand m 1L = 1L then
        Error "dyadic value is not an integer"
      else halve (Int64.div m 2L) (k - 1)
    in
    halve d.mantissa (-d.exponent) >>= fun mag ->
    if d.sign < 0 then of_checked (Int64_checked.neg mag)
    else Ok mag

(* ---------- CRC-32 (port of cloq/coq/Cloq.v crc32) ----------
   Cross-check: crc32 of the bytes of "123456789" is 3421780262
   (0xCBF43926), proved in Cloq.v as crc_known by vm_compute. *)
let crc32 (bs : int list) : int64 =
  let crcstep c =
    if Int64.logand c 1L = 1L then
      Int64.logxor (Int64.shift_right_logical c 1) 3988292384L
    else Int64.shift_right_logical c 1
  in
  let rec repeat n c = if n = 0 then c else repeat (n - 1) (crcstep c) in
  let init = 4294967295L in
  let acc =
    List.fold_left
      (fun a b -> repeat 8 (Int64.logxor a (Int64.of_int b)))
      init bs
  in
  Int64.logxor 4294967295L acc

(* ---------- KSB+ container ---------- *)

let ksb_magic = [ 75; 83; 66; 43; 0; 1; 0; 20; 0; 0; 0; 0 ]
let max_payload = 16777216

let build_container (payload : int list) : (int list, string) result =
  let len = List.length payload in
  if len > max_payload then Error "KSB+ payload exceeds 16777216 bytes"
  else
    Ok
      (ksb_magic @ be32_bytes (Int64.of_int len)
      @ be32_bytes (crc32 payload)
      @ payload)

let parse_container (bs : int list) : (int list, string) result =
  let n = List.length bs in
  if n < 20 then Error "KSB+ container shorter than the 20-byte header"
  else if not (List.for_all (fun b -> b >= 0 && b <= 255) bs) then
    Error "KSB+ container holds a byte outside [0, 255]"
  else
    let take k l =
      let rec go acc i = function
        | [] -> List.rev acc
        | x :: rest -> if i >= k then List.rev acc else go (x :: acc) (i + 1) rest
      in
      go [] 0 l
    in
    let drop k l =
      let rec go i = function
        | [] -> []
        | _ :: rest as l -> if i >= k then l else go (i + 1) rest
      in
      go 0 l
    in
    let magic = take 12 bs in
    if magic <> ksb_magic then Error "KSB+ magic mismatch"
    else
      let len = Int64.to_int (be (take 4 (drop 12 bs))) in
      let crc = be (take 4 (drop 16 bs)) in
      let payload = drop 20 bs in
      if len <> List.length payload then
        Error "KSB+ length field does not match the payload length"
      else if crc <> crc32 payload then
        Error "KSB+ CRC-32 mismatch (corrupted payload)"
      else Ok payload

(* ---------- Numerical requests and responses ---------- *)

type request = { n : int; a : int64 list list; b : int64 list }
type response = { x : int64 list }

let dim_ok n = n >= 1 && n <= 32

(* Split a list into consecutive 8-byte words. *)
let words_of_bytes (bs : int list) : (int list list, string) result =
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | l ->
        let rec take8 k taken rest =
          match rest with
          | [] -> (List.rev taken, [])
          | x :: r -> if k >= 8 then (List.rev taken, rest) else take8 (k + 1) (x :: taken) r
        in
        let w, rest = take8 0 [] l in
        if List.length w <> 8 then Error "truncated FP64 word"
        else go (w :: acc) rest
  in
  go [] bs

let encode_int (v : int64) : (int list, string) result =
  int64_to_dyadic v >>= fun d -> fp64_encode d

let decode_int (w : int list) : (int64, string) result =
  fp64_decode w >>= fun d -> dyadic_to_int64 d

let build_request (req : request) : (int list, string) result =
  if not (dim_ok req.n) then Error "request dimension outside [1, 32]"
  else if List.length req.a <> req.n then
    Error "request matrix row count does not match n"
  else if not (List.for_all (fun row -> List.length row = req.n) req.a) then
    Error "request matrix row length does not match n"
  else if List.length req.b <> req.n then
    Error "request vector length does not match n"
  else
    let flat = List.concat req.a @ req.b in
    let rec encode acc = function
      | [] -> Ok (List.rev acc)
      | v :: rest ->
          encode_int v >>= fun w -> encode (w :: acc) rest
    in
    encode [] flat >>= fun words ->
    let payload =
      [ 67; 76; 65; 49 ] @ be32_bytes (Int64.of_int req.n)
      @ List.concat words
    in
    build_container payload

let parse_request (bs : int list) : (request, string) result =
  parse_container bs >>= fun payload ->
  if List.length payload < 8 then Error "request payload too short"
  else
    let take k l =
      let rec go acc i = function
        | [] -> List.rev acc
        | x :: rest -> if i >= k then List.rev acc else go (x :: acc) (i + 1) rest
      in
      go [] 0 l
    in
    let drop k l =
      let rec go i = function
        | [] -> []
        | _ :: rest as l -> if i >= k then l else go (i + 1) rest
      in
      go 0 l
    in
    if take 4 payload <> [ 67; 76; 65; 49 ] then
      Error "request payload does not start with CLA1"
    else
      let n = Int64.to_int (be (take 4 (drop 4 payload))) in
      if not (dim_ok n) then Error "request dimension outside [1, 32]"
      else
        let words_bytes = drop 8 payload in
        if List.length words_bytes <> 8 * (n * n + n) then
          Error "request word count does not match n"
        else
          words_of_bytes words_bytes >>= fun words ->
          let rec decode acc = function
            | [] -> Ok (List.rev acc)
            | w :: rest -> decode_int w >>= fun v -> decode (v :: acc) rest
          in
          decode [] words >>= fun flat ->
          let rec take_n k l =
            if k = 0 then ([], l)
            else
              match l with
              | [] -> ([], [])
              | x :: rest ->
                  let taken, rem = take_n (k - 1) rest in
                  (x :: taken, rem)
          in
          let rec rows acc l k =
            if k = 0 then (List.rev acc, l)
            else
              let row, rem = take_n n l in
              rows (row :: acc) rem (k - 1)
          in
          let a, b = rows [] flat n in
          Ok { n; a; b }

let build_response (resp : response) (n : int) : (int list, string) result =
  if not (dim_ok n) then Error "response dimension outside [1, 32]"
  else if List.length resp.x <> n then
    Error "response length does not match n"
  else
    let rec encode acc = function
      | [] -> Ok (List.rev acc)
      | v :: rest ->
          encode_int v >>= fun w -> encode (w :: acc) rest
    in
    encode [] resp.x >>= fun words ->
    let payload =
      [ 67; 76; 88; 49 ] @ be32_bytes (Int64.of_int n) @ List.concat words
    in
    build_container payload

let parse_response (bs : int list) (n : int) : (response, string) result =
  parse_container bs >>= fun payload ->
  if List.length payload < 8 then Error "response payload too short"
  else
    let take k l =
      let rec go acc i = function
        | [] -> List.rev acc
        | x :: rest -> if i >= k then List.rev acc else go (x :: acc) (i + 1) rest
      in
      go [] 0 l
    in
    let drop k l =
      let rec go i = function
        | [] -> []
        | _ :: rest as l -> if i >= k then l else go (i + 1) rest
      in
      go 0 l
    in
    if take 4 payload <> [ 67; 76; 88; 49 ] then
      Error "response payload does not start with CLX1"
    else
      let m = Int64.to_int (be (take 4 (drop 4 payload))) in
      if m <> n then Error "response dimension does not match the request"
      else
        let words_bytes = drop 8 payload in
        if List.length words_bytes <> 8 * n then
          Error "response word count does not match n"
        else
          words_of_bytes words_bytes >>= fun words ->
          let rec decode acc = function
            | [] -> Ok (List.rev acc)
            | w :: rest -> decode_int w >>= fun v -> decode (v :: acc) rest
          in
          decode [] words >>= fun x -> Ok { x }

(* ---------- Exact-integer residual verification ---------- *)

(* dot product over int64, failing closed on overflow. *)
let dot (a : int64 list) (b : int64 list) : (int64, string) result =
  if List.length a <> List.length b then
    Error "dot product length mismatch"
  else
    let rec go acc = function
      | [], [] -> Ok acc
      | x :: xs, y :: ys ->
          of_checked (Int64_checked.mul x y) >>= fun p ->
          of_checked (Int64_checked.add acc p) >>= fun acc' -> go acc' (xs, ys)
      | _ -> Error "unreachable dot product"
    in
    go 0L (a, b)

(* Exact residual: every component of b - A*x must be 0. An
   overflow anywhere is an error, not a pass. *)
let residual_check (a : int64 list list) (b : int64 list) (x : int64 list)
    : (bool, string) result =
  if List.length a <> List.length b then
    Error "residual row count does not match b"
  else
    let rec go = function
      | [], [] -> Ok true
      | row :: rows, bi :: bs ->
          dot row x >>= fun d ->
          of_checked (Int64_checked.sub bi d) >>= fun r ->
          if r <> 0L then Ok false else go (rows, bs)
      | _ -> Error "unreachable residual"
    in
    go (a, b)

(* Verify a candidate response (raw KSB+ bytes) against a request.
   Ok true = the exact residual is zero (certified). Ok false = the
   residual is nonzero (rejected, not an error). Error = malformed
   bytes, a non-integer or out-of-range value, or an overflow in the
   residual computation. *)
let verify_response (req : request) (resp_bytes : int list)
    : (bool, string) result =
  parse_response resp_bytes req.n >>= fun resp ->
  residual_check req.a req.b resp.x

(* ---------- CLOQ obligations ---------- *)

let obligations () : Obligations.obligation list =
  let open Obligations in
  [ { id = "PH11B-CLOQ-001";
      proposition = "KSB+ canonical binary representation is preserved (magic, length, CRC-32)";
      source = "ml/cloq_bridge.ml";
      dependencies = [ "cloq/coq/Cloq.v" ];
      evidence = ByConstruction;
      status = "Discharged" };
    { id = "PH11B-CLOQ-002";
      proposition = "Every FP64 word is big-endian and decodes to an exact dyadic rational";
      source = "ml/cloq_bridge.ml";
      dependencies = [ "coq/CloqBridge.v" ];
      evidence = NeedsCoq;
      status = "Unresolved: coqc 8.18.0 unavailable on this host" };
    { id = "PH11B-CLOQ-003";
      proposition = "A certified response has exact integer residual zero (b - A*x = 0)";
      source = "ml/cloq_bridge.ml";
      dependencies = [ "coq/CloqBridge.v" ];
      evidence = NeedsCoq;
      status = "Unresolved: coqc 8.18.0 unavailable on this host" };
    { id = "PH11B-CLOQ-004";
      proposition = "No forward-error accuracy is claimed from backward-error bounds alone";
      source = "ml/cloq_bridge.ml";
      dependencies = [ "coq/CloqBridge.v" ];
      evidence = ByConstruction;
      status = "Discharged" };
    { id = "PH11B-CLOQ-005";
      proposition = "Numerical certificates do not override financial conservation or settlement invariants";
      source = "ml/cloq_bridge.ml";
      dependencies = [ "coq/FinanceRefinement.v" ];
      evidence = NeedsCoq;
      status = "Unresolved: coqc 8.18.0 unavailable on this host" } ]
