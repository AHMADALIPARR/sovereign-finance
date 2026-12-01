(* Arbitrary-precision integers, stdlib only (stand-in for rug::Integer).
   Sign-magnitude; magnitude is little-endian base 2^24 limbs, no leading zeros. *)
(* SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
   Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust. *)

let limb_bits = 24
let base = 1 lsl limb_bits
let mask = base - 1

type t = { sign : int; mag : int array } (* sign in {-1,0,1}; mag = [||] iff sign = 0 *)

let zero = { sign = 0; mag = [||] }

let normalize_mag (a : int array) : int array =
  let n = ref (Array.length a) in
  while !n > 0 && a.(!n - 1) = 0 do decr n done;
  if !n = Array.length a then a else Array.sub a 0 !n

let make sign mag =
  let mag = normalize_mag mag in
  if Array.length mag = 0 then zero else { sign; mag }

let of_int (x : int) : t =
  if x = 0 then zero
  else begin
    let s = if x < 0 then -1 else 1 in
    let limbs = ref [] in
    let v = ref (Stdlib.abs x) in
    while !v <> 0 do
      limbs := (!v land mask) :: !limbs;
      v := !v lsr limb_bits
    done;
    make s (Array.of_list (List.rev !limbs))
  end

let one = of_int 1
let two = of_int 2

let cmp_mag (a : int array) (b : int array) : int =
  let la = Array.length a and lb = Array.length b in
  if la <> lb then compare la lb
  else begin
    let r = ref 0 and i = ref (la - 1) in
    while !r = 0 && !i >= 0 do
      if a.(!i) <> b.(!i) then r := compare a.(!i) b.(!i);
      decr i
    done;
    !r
  end

let add_mag a b =
  let la = Array.length a and lb = Array.length b in
  let n = max la lb + 1 in
  let r = Array.make n 0 in
  let carry = ref 0 in
  for i = 0 to n - 1 do
    let s = (if i < la then a.(i) else 0) + (if i < lb then b.(i) else 0) + !carry in
    r.(i) <- s land mask;
    carry := s lsr limb_bits
  done;
  normalize_mag r

(* a >= b required *)
let sub_mag a b =
  let la = Array.length a and lb = Array.length b in
  let r = Array.make la 0 in
  let borrow = ref 0 in
  for i = 0 to la - 1 do
    let s = a.(i) - (if i < lb then b.(i) else 0) - !borrow in
    if s < 0 then (r.(i) <- s + base; borrow := 1) else (r.(i) <- s; borrow := 0)
  done;
  normalize_mag r

let mul_mag a b =
  let la = Array.length a and lb = Array.length b in
  if la = 0 || lb = 0 then [||]
  else begin
    let r = Array.make (la + lb) 0 in
    for i = 0 to la - 1 do
      let carry = ref 0 in
      let ai = a.(i) in
      for j = 0 to lb - 1 do
        let t = r.(i + j) + ai * b.(j) + !carry in
        r.(i + j) <- t land mask;
        carry := t lsr limb_bits
      done;
      let k = ref (i + lb) in
      while !carry <> 0 do
        let t = r.(!k) + !carry in
        r.(!k) <- t land mask;
        carry := t lsr limb_bits;
        incr k
      done
    done;
    normalize_mag r
  end

let neg a = { a with sign = - a.sign }
let abs a = if a.sign < 0 then neg a else a
let sign a = a.sign
let is_zero a = a.sign = 0

let add a b =
  if a.sign = 0 then b else if b.sign = 0 then a
  else if a.sign = b.sign then make a.sign (add_mag a.mag b.mag)
  else begin
    let c = cmp_mag a.mag b.mag in
    if c = 0 then zero
    else if c > 0 then make a.sign (sub_mag a.mag b.mag)
    else make b.sign (sub_mag b.mag a.mag)
  end

let sub a b = add a (neg b)
let mul a b = if a.sign = 0 || b.sign = 0 then zero else make (a.sign * b.sign) (mul_mag a.mag b.mag)

let compare a b =
  if a.sign <> b.sign then Stdlib.compare a.sign b.sign
  else if a.sign >= 0 then cmp_mag a.mag b.mag
  else cmp_mag b.mag a.mag

let equal a b = compare a b = 0
let lt a b = compare a b < 0
let le a b = compare a b <= 0
let gt a b = compare a b > 0
let ge a b = compare a b >= 0

let bit_length_mag m =
  let n = Array.length m in
  if n = 0 then 0
  else begin
    let top = m.(n - 1) in
    let b = ref 0 and v = ref top in
    while !v > 0 do incr b; v := !v lsr 1 done;
    (n - 1) * limb_bits + !b
  end

let bit_length a = bit_length_mag a.mag
let test_bit_mag m i =
  let li = i / limb_bits in
  li < Array.length m && (m.(li) lsr (i mod limb_bits)) land 1 = 1

let is_odd a = test_bit_mag a.mag 0

let shift_left_mag m s =
  if Array.length m = 0 then [||]
  else begin
    let ls = s / limb_bits and bs = s mod limb_bits in
    let n = Array.length m in
    let r = Array.make (n + ls + 1) 0 in
    for i = 0 to n - 1 do
      let v = m.(i) lsl bs in
      r.(i + ls) <- r.(i + ls) lor (v land mask);
      r.(i + ls + 1) <- r.(i + ls + 1) lor (v lsr limb_bits)
    done;
    normalize_mag r
  end

(* floor shift of the magnitude *)
let shift_right_mag m s =
  let ls = s / limb_bits and bs = s mod limb_bits in
  let n = Array.length m in
  if ls >= n then [||]
  else begin
    let r = Array.make (n - ls) 0 in
    for i = 0 to n - ls - 1 do
      let lo = m.(i + ls) lsr bs in
      let hi = if i + ls + 1 < n then (m.(i + ls + 1) lsl (limb_bits - bs)) land mask else 0 in
      r.(i) <- (lo lor hi) land mask
    done;
    normalize_mag r
  end

let shift_left a s = if a.sign = 0 then zero else make a.sign (shift_left_mag a.mag s)

(* floor(a / 2^s) for a >= 0 *)
let shift_right a s =
  if a.sign < 0 then invalid_arg "Bigint.shift_right: negative"
  else if a.sign = 0 then zero else make 1 (shift_right_mag a.mag s)

(* ceil(a / 2^s) for a >= 0 *)
let ceil_shift a s =
  let q = shift_right a s in
  if equal (shift_left q s) a then q else add q one

let pow2 s = shift_left one s

(* truncated division of magnitudes, bit by bit *)
let divmod_mag a b =
  if Array.length b = 0 then raise Division_by_zero;
  if cmp_mag a b < 0 then ([||], a)
  else begin
    let nb = bit_length_mag a in
    let q = Array.make (Array.length a) 0 in
    let r = ref [||] in
    for i = nb - 1 downto 0 do
      r := shift_left_mag !r 1;
      if test_bit_mag a i then
        r := (if Array.length !r = 0 then [| 1 |] else (let c = Array.copy !r in c.(0) <- c.(0) lor 1; c));
      if cmp_mag !r b >= 0 then begin
        r := sub_mag !r b;
        q.(i / limb_bits) <- q.(i / limb_bits) lor (1 lsl (i mod limb_bits))
      end
    done;
    (normalize_mag q, !r)
  end

(* truncating quotient / remainder (sign of remainder = sign of dividend), like rug *)
let quot_rem a b =
  if b.sign = 0 then raise Division_by_zero;
  let (q, r) = divmod_mag a.mag b.mag in
  (make (a.sign * b.sign) q, make a.sign r)

let quot a b = fst (quot_rem a b)
let rem a b = snd (quot_rem a b)

(* floor division / modulo (Haskell div / mod) *)
let fdiv_mod a b =
  let (q, r) = quot_rem a b in
  if r.sign <> 0 && r.sign <> b.sign then (sub q one, add r b) else (q, r)

let rec pow a e = if e <= 0 then one else if e mod 2 = 0 then (let h = pow a (e / 2) in mul h h) else mul a (pow a (e - 1))

(* binary gcd on magnitudes *)
let gcd a b =
  let a = ref (abs a) and b = ref (abs b) in
  if is_zero !a then !b else if is_zero !b then !a
  else begin
    let shift = ref 0 in
    while not (is_odd !a) && not (is_odd !b) do
      a := shift_right !a 1; b := shift_right !b 1; incr shift
    done;
    while not (is_odd !a) do a := shift_right !a 1 done;
    while not (is_zero !b) do
      while not (is_odd !b) do b := shift_right !b 1 done;
      if gt !a !b then (let t = !a in a := !b; b := t);
      b := sub !b !a
    done;
    shift_left !a !shift
  end

let to_string a =
  if a.sign = 0 then "0"
  else begin
    let chunk = of_int 10000000 in
    let parts = ref [] in
    let v = ref (abs a) in
    while not (is_zero !v) do
      let (q, r) = quot_rem !v chunk in
      let ri = Array.fold_right (fun l acc -> acc * base + l) r.mag 0 in
      parts := ri :: !parts;
      v := q
    done;
    let buf = Buffer.create 32 in
    if a.sign < 0 then Buffer.add_char buf '-';
    (match !parts with
     | [] -> ()
     | first :: rest ->
       Buffer.add_string buf (string_of_int first);
       List.iter (fun p -> Buffer.add_string buf (Printf.sprintf "%07d" p)) rest);
    Buffer.contents buf
  end

(* only for values known to fit in an OCaml int *)
let to_int a =
  let v = Array.fold_right (fun l acc -> acc * base + l) a.mag 0 in
  if a.sign < 0 then - v else v

let of_string s =
  let neg_ = String.length s > 0 && s.[0] = '-' in
  let start = if neg_ then 1 else 0 in
  let r = ref zero in
  for i = start to String.length s - 1 do
    r := add (mul !r (of_int 10)) (of_int (Char.code s.[i] - 48))
  done;
  if neg_ then neg !r else !r
