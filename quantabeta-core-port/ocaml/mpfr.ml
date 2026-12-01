(* MPFR-style binary floating point for the port of crates/true-entropy (rug::Float).
   Values are exact rationals representable in p significand bits; each operation is
   computed exactly then rounded once. log2 is correctly rounded (Ziv loop over
   rigorous fixed-point bounds). *)
(* SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
   Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust. *)

module B = Bigint
module Q = Rational

type round = Nearest | Up | Down

let pow2 e = if e >= 0 then Q.of_bigint (B.pow2 e) else Q.make B.one (B.pow2 (- e))

let floor_log2 (a : Q.t) =
  let e0 = B.bit_length a.Q.num - B.bit_length a.Q.den in
  if Q.compare a (pow2 e0) >= 0 then e0 else e0 - 1

let round_to p mode (x : Q.t) : Q.t =
  if Q.is_zero x then Q.zero
  else begin
    let s = Q.sign x in
    let a = Q.abs x in
    let k = p - 1 - floor_log2 a in
    let scaled = Q.mul a (pow2 k) in
    let den = scaled.Q.den in
    let (q, r) = B.quot_rem scaled.Q.num den in
    let r2 = B.mul r (B.of_int 2) in
    let q' = match mode with
      | Nearest -> if B.gt r2 den || (B.equal r2 den && B.is_odd q) then B.add q B.one else q
      | Up -> if B.sign r > 0 && s > 0 then B.add q B.one else q
      | Down -> if B.sign r > 0 && s < 0 then B.add q B.one else q in
    let v = Q.div (Q.of_bigint q') (pow2 k) in
    if s < 0 then Q.neg v else v
  end

let of_integer p c = round_to p Nearest (Q.of_bigint c)
let add p a b = round_to p Nearest (Q.add a b)
let sub p a b = round_to p Nearest (Q.sub a b)
let mul p a b = round_to p Nearest (Q.mul a b)
let div p a b = round_to p Nearest (Q.div a b)

(* lo <= log2 c <= hi for integer c >= 1, with b fractional bits *)
let log2_bounds (c : B.t) (b : int) : Q.t * Q.t =
  if B.lt c B.one then invalid_arg "log2_bounds: c < 1";
  let e = B.bit_length c - 1 in
  if B.equal c (B.pow2 e) then (Q.of_int e, Q.of_int e)
  else begin
    let f = b + 32 in
    let two = B.pow2 (f + 1) in
    let bits x0 sq halve =
      let x = ref x0 and acc = ref B.zero in
      for _ = 1 to b do
        let y = sq !x in
        if B.ge y two then (x := halve y; acc := B.add (B.mul !acc B.two) B.one)
        else (x := y; acc := B.mul !acc B.two)
      done;
      !acc in
    let lo = bits (B.shift_right (B.shift_left c f) e) (fun v -> B.shift_right (B.mul v v) f)
        (fun v -> B.shift_right v 1) in
    let hi = bits (B.ceil_shift (B.shift_left c f) e) (fun v -> B.ceil_shift (B.mul v v) f)
        (fun v -> B.ceil_shift v 1) in
    let scale = B.pow2 b in
    (Q.add (Q.of_int e) (Q.make lo scale), Q.add (Q.of_int e) (Q.make (B.add hi B.one) scale))
  end

(* correctly rounded log2 of a positive integer value *)
let log2 p mode (x : Q.t) : Q.t =
  if not (B.equal x.Q.den B.one) || B.sign x.Q.num <= 0 then
    invalid_arg "log2: only positive integers are needed here";
  let rec ziv b =
    let (lo, hi) = log2_bounds x.Q.num b in
    let rl = round_to p mode lo and rh = round_to p mode hi in
    if Q.equal rl rh then rl else ziv (2 * b) in
  ziv (p + 16)

(* rational -> float, round to nearest (53 bits), normal range *)
let to_float (x : Q.t) : float =
  if Q.is_zero x then 0.0
  else begin
    let r = round_to 53 Nearest x in
    let k = B.bit_length r.Q.den - 1 in
    let m = r.Q.num in
    let mf = float_of_string (B.to_string m) in
    ldexp mf (- k)
  end
