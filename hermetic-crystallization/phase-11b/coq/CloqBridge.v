(* Phase 11.B — Coq: CLOQ bridge (ML compiler to numerical certificates). *)
(* SPDX-License-Identifier: AGPL-3.0-only *)
(*
   The ML compiler's numerical requests go to q through the
   CLOQ protocol, and Coq checks the numerical certificates.
   This file mirrors cloq/coq/Cloq.v (KSB+ container, big-endian
   words, crc32, fp64, backcheck, check_sound) in the phase-11b
   namespace and connects it to the ML bridge:
   - CRC32 is the real algorithm (poly 0xEDB88320); [crc_known]
     is the known vector, proved by computation.
   - Bytes and words are Z (binary), NOT nat: a 32-bit value as
     a nat is a unary term with billions of constructors, which
     exhausts memory on any computation. All word arithmetic is
     Z with Z.lxor / Z.shiftr / Z.land.
   - The KSB+ container is magic + BE length + BE crc32 +
     payload. The BE round-trip and the container round-trip
     are open obligations (PH11B-CLOQ-007, PH11B-CLOQ-008):
     they need bit-level shift/land lemmas and firstn/skipn
     reasoning that is not attempted in an unchecked file.
     [bridge_sound] does NOT depend on them.
   - [fp64_decode] turns 8 big-endian bytes into an exact
     dyadic (mantissa, exponent): value = mantissa * 2^exponent.
     Only finite values decode; infinities and NaNs give None.
   - The bridge check verifies the container, the CRC, and the
     EXACT-INTEGER residual of the 1-D equation a*x = b (the
     request encodes a and b, the response encodes x). The
     residual is computed by aligning the dyadic exponents and
     doing exact Z arithmetic; no float is trusted.
   - [bridge_sound] is the check_sound-style theorem: a passing
     check certifies the exact residual condition. It does NOT
     claim forward-error accuracy (the mission forbids inferring
     forward error from a backward-error bound), and a numerical
     certificate never overrides a financial invariant.
   The multi-equation residual (a full linear system) is an
   open obligation (PH11B-CLOQ-006).
*)

From Coq Require Import ZArith List Bool Lia.
Import ListNotations.
Open Scope Z_scope.

(* --- CRC32 (poly 0xEDB88320 = 3988292384) --- *)

Definition crc_poly : Z := 3988292384.
Definition crc_init : Z := 4294967295.

Fixpoint crc_step (crc : Z) (n : nat) : Z :=
  match n with
  | O => crc
  | S n' =>
      let crc' := if Z.odd crc
                  then Z.lxor (Z.shiftr crc 1) crc_poly
                  else Z.shiftr crc 1 in
      crc_step crc' n'
  end.

Fixpoint crc32 (crc : Z) (bs : list Z) : Z :=
  match bs with
  | [] => Z.lxor crc crc_init
  | b :: rest => crc32 (crc_step (Z.lxor crc b) 8%nat) rest
  end.

Definition crc32_of (bs : list Z) : Z := crc32 crc_init bs.

(* The known vector: crc32 of the bytes of "123456789". *)
Lemma crc_known : crc32_of [49; 50; 51; 52; 53; 54; 55; 56; 57] = 3421780262.
Proof. reflexivity. Qed.

(* --- big-endian words --- *)

Definition be32 (n : Z) : list Z :=
  [Z.shiftr n 24;
   Z.land (Z.shiftr n 16) 255;
   Z.land (Z.shiftr n 8) 255;
   Z.land n 255].

Definition be_to_Z (bs : list Z) : Z :=
  fold_left (fun acc b => acc * 256 + b) bs 0.

(* --- KSB+ container --- *)

Definition ksb_magic : list Z := [75; 83; 66; 43; 0; 1; 0; 20; 0; 0; 0; 0].

Definition wrap (payload : list Z) : list Z :=
  ksb_magic ++ be32 (Z.of_nat (length payload))
            ++ be32 (crc32_of payload) ++ payload.

Definition unwrap (bs : list Z) : option (list Z) :=
  let magic := firstn 12 bs in
  let len_bs := firstn 4 (skipn 12 bs) in
  let crc_bs := firstn 4 (skipn 16 bs) in
  let payload := skipn 20 bs in
  if list_eq_dec Z.eq_dec magic ksb_magic then
    if Z.eq_dec (be_to_Z len_bs) (Z.of_nat (length payload)) then
      if Z.eq_dec (be_to_Z crc_bs) (crc32_of payload) then
        Some payload
      else None
    else None
  else None.

(* --- exact dyadic rationals from finite binary64 --- *)
(* A dyadic is (mantissa, exponent): value = mantissa * 2^exponent. *)

Definition dyadic : Type := Z * Z.

Definition fp64_decode (bs : list Z) : option dyadic :=
  match bs with
  | [b0; b1; b2; b3; b4; b5; b6; b7] =>
      let w := be_to_Z bs in
      let sign := Z.shiftr w 63 in
      let exp := Z.land (Z.shiftr w 52) 2047 in
      let frac := Z.land w 4503599627370495 in
      if (exp =? 2047)%Z then None
      else if (exp =? 0)%Z then
        Some ((-1) ^ sign * frac, -1074)
      else
        Some ((-1) ^ sign * (4503599627370496 + frac), exp - 1075)
  | _ => None
  end.

(* 1.0 is 0x3FF0000000000000: sign 0, exp 1023, frac 0. *)
Lemma fp64_one : fp64_decode [63; 240; 0; 0; 0; 0; 0; 0]
                 = Some (4503599627370496, -52).
Proof. reflexivity. Qed.

(* +0.0 decodes to the zero dyadic. *)
Lemma fp64_zero : fp64_decode [0; 0; 0; 0; 0; 0; 0; 0] = Some (0, -1074).
Proof. reflexivity. Qed.

(* --- the exact-integer residual for a*x = b --- *)
(* Align the exponents (take the minimum), scale the mantissas
   by exact powers of two, and subtract. The residual is zero
   exactly when a*x = b as dyadics. *)

Definition dyadic_mul (d1 d2 : dyadic) : dyadic :=
  let '(m1, e1) := d1 in
  let '(m2, e2) := d2 in
  (m1 * m2, e1 + e2).

Definition residual_num (a x b : dyadic) : Z :=
  let '(ma, ea) := a in
  let '(mx, ex) := x in
  let '(mb, eb) := b in
  let eprod := ea + ex in
  let emin := Z.min eprod eb in
  ma * mx * 2 ^ (eprod - emin) - mb * 2 ^ (eb - emin).

Definition residual_zero (a x b : dyadic) : bool :=
  (residual_num a x b =? 0)%Z.

Lemma residual_zero_correct : forall ma ea mx ex mb eb,
  residual_zero (ma, ea) (mx, ex) (mb, eb) = true ->
  ma * mx * 2 ^ (ea + ex - Z.min (ea + ex) eb)
  = mb * 2 ^ (eb - Z.min (ea + ex) eb).
Proof.
  intros ma ea mx ex mb eb H.
  unfold residual_zero, residual_num in H. simpl in H.
  apply Z.eqb_eq in H. lia.
Qed.

(* --- the bridge check and its soundness --- *)

(* A numerical request is the KSB+ container of a payload that
   decodes to [a; b] (two dyadics, 16 bytes); a response is the
   KSB+ container of a payload decoding to [x] (one dyadic,
   8 bytes). The check verifies both containers and the CRCs,
   then the exact-integer residual. *)
Definition decode_two (payload : list Z) : option (dyadic * dyadic) :=
  match payload with
  | b0 :: b1 :: b2 :: b3 :: b4 :: b5 :: b6 :: b7 ::
    c0 :: c1 :: c2 :: c3 :: c4 :: c5 :: c6 :: c7 :: [] =>
      match fp64_decode [b0; b1; b2; b3; b4; b5; b6; b7],
            fp64_decode [c0; c1; c2; c3; c4; c5; c6; c7] with
      | Some a, Some b => Some (a, b)
      | _, _ => None
      end
  | _ => None
  end.

Definition decode_one (payload : list Z) : option dyadic :=
  match payload with
  | b0 :: b1 :: b2 :: b3 :: b4 :: b5 :: b6 :: b7 :: [] =>
      fp64_decode [b0; b1; b2; b3; b4; b5; b6; b7]
  | _ => None
  end.

Definition bridge_check (req res : list Z) : bool :=
  match unwrap req, unwrap res with
  | Some req_payload, Some res_payload =>
      match decode_two req_payload, decode_one res_payload with
      | Some (a, b), Some x => residual_zero a x b
      | _, _ => false
      end
  | _, _ => false
  end.

(* The certificate: the response's decoded value satisfies the
   request's equation exactly (the exact-integer residual is
   zero). This is a backward-error certificate only. *)
Definition certified (req res : list Z) : Prop :=
  exists req_payload res_payload a b x,
    unwrap req = Some req_payload /\
    unwrap res = Some res_payload /\
    decode_two req_payload = Some (a, b) /\
    decode_one res_payload = Some x /\
    residual_num a x b = 0.

Theorem bridge_sound : forall req res,
  bridge_check req res = true -> certified req res.
Proof.
  intros req res H. unfold bridge_check in H.
  destruct (unwrap req) as [req_payload |] eqn:Er; [| discriminate H].
  destruct (unwrap res) as [res_payload |] eqn:Es; [| discriminate H].
  destruct (decode_two req_payload) as [[a b] |] eqn:Ed2; [| discriminate H].
  destruct (decode_one res_payload) as [x |] eqn:Ed1; [| discriminate H].
  unfold residual_zero in H. apply Z.eqb_eq in H.
  exists req_payload, res_payload, a, b, x.
  split; [exact Er |].
  split; [exact Es |].
  split; [exact Ed2 |].
  split; [exact Ed1 |].
  exact H.
Qed.
