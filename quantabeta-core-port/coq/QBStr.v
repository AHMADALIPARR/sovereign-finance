(* Decimal rendering of Z / Q (rug Display) and string helpers. Coq stdlib only. *)
(* SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
   Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust. *)

From Coq Require Import ZArith QArith String Ascii List.
Open Scope Z_scope.
Open Scope string_scope.

Fixpoint digits_aux (fuel : nat) (n : Z) (acc : string) : string :=
  match fuel with
  | O => acc
  | S f =>
    let d := Z.rem n 10 in
    let c := String (ascii_of_nat (48 + Z.to_nat d)%nat) acc in
    let q := Z.quot n 10 in
    if Z.eqb q 0 then c else digits_aux f q c
  end.

(* rug::Integer Display *)
Definition z_str (z : Z) : string :=
  let fuel := S (Z.to_nat (Z.log2_up (Z.abs z) + 2)) in
  if Z.ltb z 0 then "-" ++ digits_aux fuel (- z) "" else digits_aux fuel z "".

(* rug::Rational Display: "num" when den = 1, else "num/den" (canonical form) *)
Definition q_str (q : Q) : string :=
  let r := Qred q in
  if Z.eqb (Zpos (Qden r)) 1 then z_str (Qnum r)
  else z_str (Qnum r) ++ "/" ++ z_str (Zpos (Qden r)).

Definition nl : string := String (ascii_of_nat 10) EmptyString.

Fixpoint join (sep : string) (l : list string) : string :=
  match l with
  | nil => ""
  | x :: nil => x
  | x :: rest => x ++ sep ++ join sep rest
  end.

(* number of UTF-8 code points (atom_length/2, str::chars().count()) *)
Fixpoint utf8_len (s : string) : nat :=
  match s with
  | EmptyString => O
  | String c rest =>
    let b := nat_of_ascii c in
    if Nat.eqb (Nat.land b 192) 128 then utf8_len rest else S (utf8_len rest)
  end.
