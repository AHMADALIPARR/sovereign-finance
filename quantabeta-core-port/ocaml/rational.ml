(* Exact rationals over Bigint (stand-in for rug::Rational / Haskell Rational). *)
(* SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
   Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust. *)

type t = { num : Bigint.t; den : Bigint.t } (* den > 0, gcd(num, den) = 1 *)

let make n d =
  if Bigint.is_zero d then raise Division_by_zero;
  let g = Bigint.gcd n d in
  let n = Bigint.quot n g and d = Bigint.quot d g in
  if Bigint.sign d < 0 then { num = Bigint.neg n; den = Bigint.neg d } else { num = n; den = d }

let of_bigint n = { num = n; den = Bigint.one }
let of_int i = of_bigint (Bigint.of_int i)
let of_ints n d = make (Bigint.of_int n) (Bigint.of_int d)
let zero = of_int 0
let one = of_int 1

let add a b = make (Bigint.add (Bigint.mul a.num b.den) (Bigint.mul b.num a.den)) (Bigint.mul a.den b.den)
let sub a b = make (Bigint.sub (Bigint.mul a.num b.den) (Bigint.mul b.num a.den)) (Bigint.mul a.den b.den)
let mul a b = make (Bigint.mul a.num b.num) (Bigint.mul a.den b.den)
let div a b =
  if Bigint.is_zero b.num then raise Division_by_zero;
  make (Bigint.mul a.num b.den) (Bigint.mul a.den b.num)
let neg a = { a with num = Bigint.neg a.num }
let abs a = { a with num = Bigint.abs a.num }
let sign a = Bigint.sign a.num
let is_zero a = Bigint.is_zero a.num
let compare a b = Bigint.compare (Bigint.mul a.num b.den) (Bigint.mul b.num a.den)
let equal a b = compare a b = 0
let lt a b = compare a b < 0
let le a b = compare a b <= 0
let gt a b = compare a b > 0
let sum l = List.fold_left add zero l

(* floor of a rational *)
let floor a = fst (Bigint.fdiv_mod a.num a.den)

(* rug::Rational Display: "num" when den = 1, else "num/den" *)
let to_string a =
  if Bigint.equal a.den Bigint.one then Bigint.to_string a.num
  else Bigint.to_string a.num ^ "/" ^ Bigint.to_string a.den
