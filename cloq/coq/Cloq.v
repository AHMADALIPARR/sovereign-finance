From Coq Require Import ZArith List Bool Lia.
Import ListNotations.
Open Scope Z_scope.

(* The checker consumes bytes of the actual request and response files. *)
Definition byte_ok (b:Z) : bool := (0 <=? b) && (b <=? 255).
Definition be (bs:list Z) : Z := fold_left (fun a b => 256*a+b) bs 0.
Definition chunk (i n:nat) (bs:list Z) := firstn n (skipn i bs).
Fixpoint same (a b:list Z) : bool :=
  match a,b with
  | [],[] => true
  | x::xs,y::ys => (x =? y) && same xs ys
  | _,_ => false
  end.
Definition crcstep (c:Z) : Z :=
  if Z.odd c then Z.lxor (Z.shiftr c 1) 3988292384 else Z.shiftr c 1.
Fixpoint repeat_crc (n:nat) (c:Z) : Z :=
  match n with O => c | S k => repeat_crc k (crcstep c) end.
Definition crc32 (bs:list Z) : Z :=
  Z.lxor 4294967295
    (fold_left (fun a b => repeat_crc 8 (Z.lxor a b)) bs 4294967295).
Definition unwrap (bs:list Z) : option (list Z) :=
  let p := skipn 20 bs in
  if forallb byte_ok bs &&
     same (firstn 12 bs) [75;83;66;43;0;1;0;20;0;0;0;0] &&
     (20 <=? Z.of_nat (length bs)) &&
     (Z.of_nat (length p) <=? 16777216) &&
     (be (chunk 12 4 bs) =? Z.of_nat (length p)) &&
     (be (chunk 16 4 bs) =? crc32 p)
  then Some p else None.

(* Each finite FP64 value is represented by its exact numerator over 2^1074. *)
Definition scale : Z := 2^1074.
Definition fp64 (bs:list Z) : option Z :=
  let w := be bs in
  let e := (w / 2^52) mod 2048 in
  let m := w mod 2^52 in
  if negb (Nat.eqb (length bs) 8) || negb (forallb byte_ok bs) || (e =? 2047)
  then None else
  let a := if e =? 0 then m else (2^52+m)*2^(e-1) in
  Some (if w >=? 2^63 then -a else a).
Fixpoint words (n:nat) (bs:list Z) : option (list Z) :=
  match n with
  | O => if Nat.eqb (length bs) 0 then Some [] else None
  | S k => match fp64 (firstn 8 bs), words k (skipn 8 bs) with
           | Some v, Some vs => Some (v::vs) | _,_ => None end
  end.
Definition dimok (n:Z) := (1 <=? n) && (n <=? 32).
Definition request (bs:list Z) : option ((nat * list Z) * list Z) :=
  match unwrap bs with
  | None => None
  | Some p => let d := be (chunk 4 4 p) in let n := Z.to_nat d in
    if same (firstn 4 p) [67;76;65;49] && dimok d then
      match words (n*n+n)%nat (skipn 8 p) with
      | Some v => Some (n, firstn (n*n)%nat v, skipn (n*n)%nat v)
      | None => None end
    else None end.
Definition response (bs:list Z) (n:nat) : option (list Z) :=
  match unwrap bs with
  | Some p => if same (firstn 4 p) [67;76;88;49] &&
                  (be (chunk 4 4 p) =? Z.of_nat n)
              then words n (skipn 8 p) else None
  | None => None end.
Definition rows (n:nat) (a:list Z) := map (fun i => chunk (i*n)%nat n a) (seq 0 n).
Definition sumz (x:list Z) := fold_left Z.add x 0.
Definition dot (a b:list Z) := sumz (map (fun p => fst p * snd p) (combine a b)).
Definition norm (x:list Z) := fold_left Z.max (map Z.abs x) 0.
Definition anorm (a:list (list Z)) := norm (map (fun r => sumz (map Z.abs r)) a).
Definition residual (a:list (list Z)) (b x:list Z) :=
  map (fun p => fst p * scale - dot (snd p) x) (combine b a).
Definition boundden (a:list (list Z)) (b x:list Z) := anorm a * norm x + norm b * scale.
Definition backward (a:list (list Z)) (b x:list Z) : Prop :=
  norm (residual a b x)*2^40 <= boundden a b x.
Definition backcheck (a:list (list Z)) (b x:list Z) : bool :=
  norm (residual a b x)*2^40 <=? boundden a b x.
Lemma backcheck_sound a b x : backcheck a b x = true -> backward a b x.
Proof. unfold backcheck, backward. apply Z.leb_le. Qed.
Definition check (req res:list Z) : bool :=
  match request req with
  | Some (n,a,b) => match response res n with
                    | Some x => backcheck (rows n a) b x
                    | None => false end
  | None => false end.
Definition certified (req res:list Z) : Prop :=
  exists n a b x, request req = Some (n,a,b) /\ response res n = Some x /\
                  backward (rows n a) b x.
Theorem check_sound req res : check req res = true -> certified req res.
Proof.
  unfold check. destruct (request req) as [[[n a] b]|] eqn:Hr; try discriminate.
  destruct (response res n) as [x|] eqn:Hs; try discriminate.
  intro H. exists n,a,b,x. split; [exact Hr|]. split; [exact Hs|].
  now apply backcheck_sound.
Qed.
Example crc_known : crc32 [49;50;51;52;53;54;55;56;57] = 3421780262.
Proof. vm_compute. reflexivity. Qed.
Example smallest_subnormal : fp64 [0;0;0;0;0;0;0;1] = Some 1.
Proof. vm_compute. reflexivity. Qed.
Example signed_zero : fp64 [128;0;0;0;0;0;0;0] = Some 0.
Proof. vm_compute. reflexivity. Qed.
Example reject_infinity : fp64 [127;240;0;0;0;0;0;0] = None.
Proof. vm_compute. reflexivity. Qed.
