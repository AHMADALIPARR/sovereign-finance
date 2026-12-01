(* SHA-256 (FIPS 180-4) over the bytes of a Coq string; lowercase hex output.
   Stdlib only. *)
(* SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
   Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust. *)

From Coq Require Import ZArith String Ascii List.
Import ListNotations.
Open Scope Z_scope.
Open Scope string_scope.

Definition m32 : Z := 4294967295.
Definition add32 (a b : Z) : Z := Z.land (a + b) m32.
Definition rotr (x n : Z) : Z := Z.land (Z.lor (Z.shiftr x n) (Z.shiftl x (32 - n))) m32.
Definition notw (x : Z) : Z := Z.lxor x m32.

Definition K : list Z := [1116352408; 1899447441; 3049323471; 3921009573; 961987163; 1508970993; 2453635748; 2870763221; 3624381080; 310598401; 607225278; 1426881987; 1925078388; 2162078206; 2614888103; 3248222580; 3835390401; 4022224774; 264347078; 604807628; 770255983; 1249150122; 1555081692; 1996064986; 2554220882; 2821834349; 2952996808; 3210313671; 3336571891; 3584528711; 113926993; 338241895; 666307205; 773529912; 1294757372; 1396182291; 1695183700; 1986661051; 2177026350; 2456956037; 2730485921; 2820302411; 3259730800; 3345764771; 3516065817; 3600352804; 4094571909; 275423344; 430227734; 506948616; 659060556; 883997877; 958139571; 1322822218; 1537002063; 1747873779; 1955562222; 2024104815; 2227730452; 2361852424; 2428436474; 2756734187; 3204031479; 3329325298].
Definition H0 : list Z := [1779033703; 3144134277; 1013904242; 2773480762; 1359893119; 2600822924; 528734635; 1541459225].

Definition bytes_of_string (s : string) : list Z :=
  List.map (fun c => Z.of_nat (nat_of_ascii c)) (list_ascii_of_string s).

Definition be64 (n : Z) : list Z :=
  List.map (fun i => Z.land (Z.shiftr n (8 * (7 - Z.of_nat i))) 255) (List.seq 0 8).

Definition pad (msg : list Z) : list Z :=
  let len := Z.of_nat (List.length msg) in
  let zeros := Z.to_nat ((55 - len) mod 64) in
  msg ++ [128] ++ List.repeat 0 zeros ++ be64 (8 * len).

Fixpoint chunks (fuel : nat) (l : list Z) : list (list Z) :=
  match fuel with
  | O => []
  | S f => match l with [] => [] | _ => firstn 64 l :: chunks f (skipn 64 l) end
  end.

Definition word_at (blk : list Z) (t : nat) : Z :=
  let b i := nth (4 * t + i) blk 0 in
  Z.lor (Z.shiftl (b 0%nat) 24) (Z.lor (Z.shiftl (b 1%nat) 16) (Z.lor (Z.shiftl (b 2%nat) 8) (b 3%nat))).

(* message schedule, built in reverse for cheap access to recent words *)
Fixpoint schedule (fuel : nat) (t : nat) (w_rev : list Z) : list Z :=
  match fuel with
  | O => w_rev
  | S f =>
    let w k := nth (t - 1 - k) w_rev 0 in (* w k = W[k] *)
    let w15 := w (t - 15)%nat in
    let w2 := w (t - 2)%nat in
    let s0 := Z.lxor (Z.lxor (rotr w15 7) (rotr w15 18)) (Z.shiftr w15 3) in
    let s1 := Z.lxor (Z.lxor (rotr w2 17) (rotr w2 19)) (Z.shiftr w2 10) in
    let wt := add32 (add32 (add32 (w (t - 16)%nat) s0) (w (t - 7)%nat)) s1 in
    schedule f (S t) (wt :: w_rev)
  end.

Definition sched (blk : list Z) : list Z :=
  let first := List.map (word_at blk) (List.seq 0 16) in
  rev (schedule 48 16 (rev first)).

Fixpoint rounds (ks ws : list Z) (st : list Z) : list Z :=
  match ks, ws, st with
  | k :: ks', w :: ws', [a; b; c; d; e; f; g; h] =>
    let s1 := Z.lxor (Z.lxor (rotr e 6) (rotr e 11)) (rotr e 25) in
    let ch := Z.lxor (Z.land e f) (Z.land (notw e) g) in
    let t1 := add32 (add32 (add32 (add32 h s1) ch) k) w in
    let s0 := Z.lxor (Z.lxor (rotr a 2) (rotr a 13)) (rotr a 22) in
    let maj := Z.lxor (Z.lxor (Z.land a b) (Z.land a c)) (Z.land b c) in
    let t2 := add32 s0 maj in
    rounds ks' ws' [add32 t1 t2; a; b; c; add32 d t1; e; f; g]
  | _, _, _ => st
  end.

Definition compress (st : list Z) (blk : list Z) : list Z :=
  List.map (fun p => add32 (fst p) (snd p)) (combine st (rounds K (sched blk) st)).

Definition hex_digit (n : Z) : ascii :=
  if Z.ltb n 10 then ascii_of_nat (48 + Z.to_nat n)%nat else ascii_of_nat (87 + Z.to_nat n)%nat.

Definition hex_word (w : Z) : string :=
  string_of_list_ascii (List.map (fun i => hex_digit (Z.land (Z.shiftr w (4 * (7 - Z.of_nat i))) 15)) (List.seq 0 8)).

Definition sha256_bytes (msg : list Z) : list Z :=
  let p := pad msg in
  fold_left compress (chunks (List.length p) p) H0.

(* format!("{:x}", Sha256::digest(s.as_bytes())) *)
Definition sha256_hex (s : string) : string :=
  List.fold_right String.append EmptyString (List.map hex_word (sha256_bytes (bytes_of_string s))).

(* FIPS 180-4 known-answer check for this helper *)
Example sha256_abc :
  sha256_hex "abc" = "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad".
Proof. vm_compute. reflexivity. Qed.
