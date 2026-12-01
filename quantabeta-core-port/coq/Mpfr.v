(* MPFR-style binary floating point for the port of crates/true-entropy (rug::Float).
   Values are exact rationals representable in p significand bits; each operation is
   computed exactly then rounded once. log2 is correctly rounded (Ziv loop over
   rigorous fixed-point bounds). Coq stdlib only. *)
(* SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
   Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust. *)

From Coq Require Import ZArith QArith Qreduction Qabs.
Open Scope Z_scope.

Inductive round := Nearest | Up | Down.

Definition bit_length (z : Z) : Z := if Z.ltb 0 z then Z.log2 z + 1 else 0.

Definition pow2 (e : Z) : Q :=
  if Z.leb 0 e then inject_Z (2 ^ e) else Qmake 1 (Z.to_pos (2 ^ (- e))).

Definition qcmp (a b : Q) : comparison := Z.compare (Qnum a * Zpos (Qden b)) (Qnum b * Zpos (Qden a)).

(* floor(log2 a) for a > 0 *)
Definition floor_log2 (a : Q) : Z :=
  let e0 := bit_length (Qnum a) - bit_length (Zpos (Qden a)) in
  match qcmp a (pow2 e0) with Lt => e0 - 1 | _ => e0 end.

Definition round_to (p : Z) (mode : round) (x : Q) : Q :=
  let x := Qred x in
  if Z.eqb (Qnum x) 0 then 0%Q
  else
    let s := Z.sgn (Qnum x) in
    let a := Qabs x in
    let k := p - 1 - floor_log2 a in
    let scaled := Qred (a * pow2 k) in
    let den := Zpos (Qden scaled) in
    let q := Z.quot (Qnum scaled) den in
    let r := Z.rem (Qnum scaled) den in
    let r2 := 2 * r in
    let q' := match mode with
      | Nearest => if Z.ltb den r2 || (Z.eqb r2 den && Z.odd q) then q + 1 else q
      | Up => if Z.ltb 0 r && Z.ltb 0 s then q + 1 else q
      | Down => if Z.ltb 0 r && Z.ltb s 0 then q + 1 else q
      end in
    let v := Qred (inject_Z q' / pow2 k) in
    if Z.ltb s 0 then Qred (- v) else v.

Definition of_integer (p c : Z) : Q := round_to p Nearest (inject_Z c).
Definition add (p : Z) (a b : Q) : Q := round_to p Nearest (a + b).
Definition sub (p : Z) (a b : Q) : Q := round_to p Nearest (a - b).
Definition mul (p : Z) (a b : Q) : Q := round_to p Nearest (a * b).
Definition div (p : Z) (a b : Q) : Q := round_to p Nearest (a / b).

Definition ceil_shift (v s : Z) : Z := Z.shiftr (v + 2 ^ s - 1) s.

Fixpoint bits_loop (n : nat) (two f : Z) (sq halve : Z -> Z) (x acc : Z) : Z :=
  match n with
  | O => acc
  | S n' =>
    let y := sq x in
    if Z.leb two y then bits_loop n' two f sq halve (halve y) (2 * acc + 1)
    else bits_loop n' two f sq halve y (2 * acc)
  end.

(* lo <= log2 c <= hi for integer c >= 1, with b fractional bits *)
Definition log2_bounds (c : Z) (b : nat) : Q * Q :=
  let e := bit_length c - 1 in
  if Z.eqb c (2 ^ e) then (inject_Z e, inject_Z e)
  else
    let f := Z.of_nat b + 32 in
    let two := 2 ^ (f + 1) in
    let lo := bits_loop b two f (fun v => Z.shiftr (v * v) f) (fun v => Z.shiftr v 1)
                (Z.shiftr (Z.shiftl c f) e) 0 in
    let hi := bits_loop b two f (fun v => ceil_shift (v * v) f) (fun v => ceil_shift v 1)
                (ceil_shift (Z.shiftl c f) e) 0 in
    let scale := Z.to_pos (2 ^ Z.of_nat b) in
    (Qred (inject_Z e + Qmake lo scale), Qred (inject_Z e + Qmake (hi + 1) scale)).

(* correctly rounded log2 of a positive integer value. The Ziv loop starts at p + 16
   fractional bits and doubles; Coq needs a bound, so it stops after 10 doublings
   and returns None if the two roundings never agree. *)
Fixpoint ziv (fuel : nat) (p : Z) (mode : round) (c : Z) (b : nat) : option Q :=
  match fuel with
  | O => None
  | S f =>
    let (lo, hi) := log2_bounds c b in
    let rl := round_to p mode lo in
    let rh := round_to p mode hi in
    if Qeq_bool rl rh then Some rl else ziv f p mode c (2 * b)
  end.

(* None where the source's operands are outside what this port needs
   (only positive integer values reach log2 in crates/true-entropy) *)
Definition log2 (p : Z) (mode : round) (x : Q) : option Q :=
  let x := Qred x in
  if negb (Z.eqb (Zpos (Qden x)) 1) || Z.leb (Qnum x) 0 then None
  else ziv 11 p mode (Qnum x) (Z.to_nat (p + 16)).
