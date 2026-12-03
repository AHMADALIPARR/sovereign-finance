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
     payload. The BE round-trip (PH11B-CLOQ-007) and the
     container round-trip (PH11B-CLOQ-008) are proved below
     ([be32_roundtrip], [be32_of_bytes], [wrap_unwrap]):
     they need bit-level shift/land lemmas, a CRC32 range
     bound through Z.log2, and firstn/skipn reasoning.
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
   The multi-equation residual (a full linear system) is
   proved below ([residuals_sound], [residuals_complete],
   [residuals_check_sound], PH11B-CLOQ-006): the residual
   list is zero exactly when every equation holds as an
   exact dyadic identity.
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

(* --- CRC32 range bound (needed for the container round-trip) ---
   A CRC32 value always fits in 32 bits, provided the input is a
   list of bytes (each in [0, 256)). The bound goes through
   Z.log2: the log2 of an lxor is at most the max of the log2s. *)

Lemma log2_lt_32 : forall x : Z, 0 <= x < 2^32 -> Z.log2 x < 32.
Proof.
  intros x Hx. destruct (Z.eq_dec x 0) as [E|E].
  - subst x. vm_compute. reflexivity.
  - assert (0 < x) by lia.
    apply (proj1 (Z.log2_lt_pow2 x 32 ltac:(lia))). lia.
Qed.

Lemma lxor_32 : forall x y : Z,
  0 <= x < 2^32 -> 0 <= y < 2^32 -> 0 <= Z.lxor x y < 2^32.
Proof.
  intros x y Hx Hy.
  assert (Hnn : 0 <= Z.lxor x y) by (apply Z.lxor_nonneg; lia).
  assert (Hlog : Z.log2 (Z.lxor x y) < 32).
  { apply Z.le_lt_trans with (Z.max (Z.log2 x) (Z.log2 y)).
    - apply Z.log2_lxor; lia.
    - assert (Z.log2 x < 32) by (apply log2_lt_32; lia).
      assert (Z.log2 y < 32) by (apply log2_lt_32; lia).
      lia. }
  destruct (Z.eq_dec (Z.lxor x y) 0) as [E|E].
  - subst. lia.
  - assert (Hpos : 0 < Z.lxor x y) by lia.
    split; [exact Hnn|].
    apply (proj2 (Z.log2_lt_pow2 _ _ Hpos)). exact Hlog.
Qed.

Lemma shiftr1_bound : forall crc : Z,
  0 <= crc < 2^32 -> 0 <= Z.shiftr crc 1 < 2^31.
Proof.
  intros crc H. rewrite Z.shiftr_div_pow2 by lia.
  change (2 ^ 1) with 2.
  assert (0 <= crc / 2) by (apply Z.div_pos; lia).
  assert (crc / 2 < 2^31).
  { apply Z.div_lt_upper_bound; lia. }
  lia.
Qed.

Lemma crc_step_bound : forall (crc : Z) (n : nat),
  0 <= crc < 2^32 -> 0 <= crc_step crc n < 2^32.
Proof.
  intros crc n. revert crc. induction n as [|n IH]; intros crc H.
  - simpl. lia.
  - simpl. apply IH. destruct (Z.odd crc) eqn:E.
    + apply lxor_32.
      * pose proof (shiftr1_bound crc H) as Hs. lia.
      * unfold crc_poly. lia.
    + pose proof (shiftr1_bound crc H) as Hs. lia.
Qed.

Lemma crc32_bound : forall (crc : Z) (bs : list Z),
  0 <= crc < 2^32 ->
  Forall (fun b => 0 <= b < 256) bs ->
  0 <= crc32 crc bs < 2^32.
Proof.
  intros crc bs. revert crc. induction bs as [|b rest IH]; intros crc H Hbytes.
  - simpl. apply lxor_32; [lia | unfold crc_init; lia].
  - cbn [crc32]. inversion Hbytes as [|x xs Hx Hxs]; subst.
    apply IH; [| exact Hxs].
    apply crc_step_bound. apply lxor_32; lia.
Qed.

Lemma crc32_of_bound : forall bs : list Z,
  Forall (fun b => 0 <= b < 256) bs -> 0 <= crc32_of bs < 2^32.
Proof.
  intros bs Hb. unfold crc32_of. apply crc32_bound; [unfold crc_init; lia | exact Hb].
Qed.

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

(* --- big-endian round-trip (PH11B-CLOQ-007) ---
   be32 encodes a 32-bit word as four big-endian bytes and
   be_to_Z decodes; both directions are the identity on their
   domains. The proofs go through Z.shiftr_div_pow2,
   Z.land_ones and the div/mod decomposition Z.rem_mul_r. *)

Lemma be_to_Z_4 : forall a b c d : Z,
  be_to_Z [a; b; c; d] = a * 2^24 + b * 2^16 + c * 2^8 + d.
Proof. intros. unfold be_to_Z. simpl. lia. Qed.

Lemma be32_roundtrip : forall n : Z,
  0 <= n < 2^32 -> be_to_Z (be32 n) = n.
Proof.
  intros n Hn. unfold be32. rewrite be_to_Z_4.
  rewrite !Z.shiftr_div_pow2 by lia.
  change 255 with (Z.ones 8).
  rewrite !Z.land_ones by lia.
  pose proof (Z.div_mod n (2^24) ltac:(lia)) as H1.
  pose proof (Z.rem_mul_r n (2^16) 256 ltac:(lia) ltac:(lia)) as H2.
  pose proof (Z.rem_mul_r n (2^8) 256 ltac:(lia) ltac:(lia)) as H3.
  replace (2^16 * 256) with (2^24) in H2 by reflexivity.
  replace (2^8 * 256) with (2^16) in H3 by reflexivity.
  change ((n / 2 ^ 16) mod 2 ^ 8) with ((n / 2 ^ 16) mod 256).
  change ((n / 2 ^ 8) mod 2 ^ 8) with ((n / 2 ^ 8) mod 256).
  lia.
Qed.

Lemma be32_of_bytes : forall a b c d : Z,
  0 <= a < 256 -> 0 <= b < 256 -> 0 <= c < 256 -> 0 <= d < 256 ->
  be32 (be_to_Z [a; b; c; d]) = [a; b; c; d].
Proof.
  intros a b c d Ha Hb Hc Hd. rewrite be_to_Z_4.
  unfold be32.
  assert (H24 : (a * 2^24 + b * 2^16 + c * 2^8 + d) / 2^24 = a).
  { replace (a * 2^24 + b * 2^16 + c * 2^8 + d)
      with (a * 2^24 + (b * 2^16 + c * 2^8 + d)) by lia.
    rewrite Z.div_add_l by lia.
    replace ((b * 2^16 + c * 2^8 + d) / 2^24) with 0 by (symmetry; apply Z.div_small; lia).
    lia. }
  assert (H16 : (a * 2^24 + b * 2^16 + c * 2^8 + d) / 2^16 = b + a * 2^8).
  { replace (a * 2^24 + b * 2^16 + c * 2^8 + d)
      with ((b + a * 2^8) * 2^16 + (c * 2^8 + d)) by lia.
    rewrite Z.div_add_l by lia.
    replace ((c * 2^8 + d) / 2^16) with 0 by (symmetry; apply Z.div_small; lia).
    lia. }
  assert (H8 : (a * 2^24 + b * 2^16 + c * 2^8 + d) / 2^8 = c + (b + a * 2^8) * 2^8).
  { replace (a * 2^24 + b * 2^16 + c * 2^8 + d)
      with ((c + (b + a * 2^8) * 2^8) * 2^8 + d) by lia.
    rewrite Z.div_add_l by lia.
    replace (d / 2^8) with 0 by (symmetry; apply Z.div_small; lia).
    lia. }
  rewrite !Z.shiftr_div_pow2 by lia.
  rewrite H24, H16, H8.
  change 255 with (Z.ones 8).
  rewrite !Z.land_ones by lia.
  change (2 ^ 8) with 256.
  assert (M2 : (b + a * 256) mod 256 = b).
  { rewrite Z.mod_add by lia. apply Z.mod_small. lia. }
  assert (M3 : (c + (b + a * 256) * 256) mod 256 = c).
  { rewrite Z.mod_add by lia. apply Z.mod_small. lia. }
  assert (M4 : (a * 2 ^ 24 + b * 2 ^ 16 + c * 256 + d) mod 256 = d).
  { replace (a * 2 ^ 24 + b * 2 ^ 16 + c * 256 + d)
      with (d + (a * 2 ^ 16 + b * 2 ^ 8 + c) * 256) by lia.
    rewrite Z.mod_add by lia. apply Z.mod_small. lia. }
  rewrite M2, M3, M4. reflexivity.
Qed.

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

(* --- KSB+ container round-trip (PH11B-CLOQ-008) ---
   wrap then unwrap is the identity on byte payloads whose
   length fits in 32 bits. The length and CRC fields round-trip
   through be32 (PH11B-CLOQ-007 + crc32_of_bound); the list
   surgery goes through firstn_app_2 / skipn_app with the
   concrete prefix lengths. *)

Lemma wrap_firstn_magic : forall payload,
  firstn 12 (wrap payload) = ksb_magic.
Proof.
  intros payload. unfold wrap.
  replace 12%nat with (length ksb_magic + 0)%nat by reflexivity.
  rewrite firstn_app_2.
  replace (firstn 0 (be32 (Z.of_nat (length payload)) ++
                      (be32 (crc32_of payload) ++ payload)))
    with (@nil Z) by reflexivity.
  apply app_nil_r.
Qed.

Lemma wrap_skipn_12 : forall payload,
  skipn 12 (wrap payload)
  = be32 (Z.of_nat (length payload)) ++ be32 (crc32_of payload) ++ payload.
Proof.
  intros payload. unfold wrap.
  replace 12%nat with (length ksb_magic + 0)%nat by reflexivity.
  rewrite skipn_app.
  replace (skipn 12 ksb_magic) with (@nil Z) by reflexivity.
  replace (12 - length ksb_magic)%nat with 0%nat by reflexivity.
  rewrite app_nil_l. reflexivity.
Qed.

Lemma wrap_firstn_len : forall payload,
  firstn 4 (skipn 12 (wrap payload))
  = be32 (Z.of_nat (length payload)).
Proof.
  intros payload. rewrite wrap_skipn_12.
  replace 4%nat with (length (be32 (Z.of_nat (length payload))) + 0)%nat
    by reflexivity.
  rewrite firstn_app_2.
  replace (firstn 0 (be32 (crc32_of payload) ++ payload))
    with (@nil Z) by reflexivity.
  apply app_nil_r.
Qed.

Lemma wrap_skipn_16 : forall payload,
  skipn 16 (wrap payload) = be32 (crc32_of payload) ++ payload.
Proof.
  intros payload. unfold wrap.
  replace 16%nat with (length ksb_magic + 4)%nat by reflexivity.
  rewrite skipn_app.
  replace (skipn 16 ksb_magic) with (@nil Z) by reflexivity.
  replace (16 - length ksb_magic)%nat with 4%nat by reflexivity.
  rewrite app_nil_l.
  replace 4%nat with (length (be32 (Z.of_nat (length payload))) + 0)%nat
    by reflexivity.
  rewrite skipn_app.
  replace (skipn 4 (be32 (Z.of_nat (length payload)))) with (@nil Z)
    by reflexivity.
  replace (4 - length (be32 (Z.of_nat (length payload))))%nat with 0%nat
    by reflexivity.
  rewrite app_nil_l. reflexivity.
Qed.

Lemma wrap_firstn_crc : forall payload,
  firstn 4 (skipn 16 (wrap payload)) = be32 (crc32_of payload).
Proof.
  intros payload. rewrite wrap_skipn_16.
  replace 4%nat with (length (be32 (crc32_of payload)) + 0)%nat
    by reflexivity.
  rewrite firstn_app_2.
  replace (firstn 0 payload) with (@nil Z) by reflexivity.
  apply app_nil_r.
Qed.

Lemma wrap_skipn_20 : forall payload,
  skipn 20 (wrap payload) = payload.
Proof.
  intros payload. unfold wrap.
  replace 20%nat with (length ksb_magic + 8)%nat by reflexivity.
  rewrite skipn_app.
  replace (skipn 20 ksb_magic) with (@nil Z) by reflexivity.
  replace (20 - length ksb_magic)%nat with 8%nat by reflexivity.
  rewrite app_nil_l.
  replace 8%nat with (length (be32 (Z.of_nat (length payload))) + 4)%nat
    by reflexivity.
  rewrite skipn_app.
  replace (skipn 8 (be32 (Z.of_nat (length payload)))) with (@nil Z)
    by reflexivity.
  replace (8 - length (be32 (Z.of_nat (length payload))))%nat with 4%nat
    by reflexivity.
  rewrite app_nil_l.
  replace 4%nat with (length (be32 (crc32_of payload)) + 0)%nat
    by reflexivity.
  rewrite skipn_app.
  replace (skipn 4 (be32 (crc32_of payload))) with (@nil Z)
    by reflexivity.
  replace (4 - length (be32 (crc32_of payload)))%nat with 0%nat
    by reflexivity.
  rewrite app_nil_l. reflexivity.
Qed.

Theorem wrap_unwrap : forall payload,
  Forall (fun b => 0 <= b < 256) payload ->
  Z.of_nat (length payload) < 2^32 ->
  unwrap (wrap payload) = Some payload.
Proof.
  intros payload Hbytes Hlen.
  unfold unwrap.
  rewrite wrap_firstn_magic, wrap_firstn_len, wrap_firstn_crc,
          wrap_skipn_20.
  cbv zeta.
  destruct (list_eq_dec Z.eq_dec ksb_magic ksb_magic) as [E|E];
    [| congruence].
  destruct (Z.eq_dec (be_to_Z (be32 (Z.of_nat (length payload))))
                     (Z.of_nat (length payload))) as [E2|E2].
  - destruct (Z.eq_dec (be_to_Z (be32 (crc32_of payload)))
                       (crc32_of payload)) as [E3|E3].
    + reflexivity.
    + exfalso. apply E3. apply be32_roundtrip.
      apply crc32_of_bound. exact Hbytes.
  - exfalso. apply E2. apply be32_roundtrip.
    split; [apply Nat2Z.is_nonneg | exact Hlen].
Qed.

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

(* --- multi-equation residuals (PH11B-CLOQ-006) ---
   The single-equation residual generalizes to a list of
   equations (a linear system): the residual list is zero
   exactly when every equation holds as an exact dyadic
   identity. Soundness and completeness are both proved, plus
   the checkable form (a boolean test on the residual list)
   that a bridge implementation runs. *)

Definition residuals_num (eqs : list (dyadic * dyadic * dyadic)) : list Z :=
  map (fun e => match e with (a, x, b) => residual_num a x b end) eqs.

Definition exact_eq (e : dyadic * dyadic * dyadic) : Prop :=
  match e with
  | ((ma, ea), (mx, ex), (mb, eb)) =>
      ma * mx * 2 ^ (ea + ex - Z.min (ea + ex) eb)
      = mb * 2 ^ (eb - Z.min (ea + ex) eb)
  end.

Lemma residuals_sound : forall eqs,
  Forall (fun r => r = 0) (residuals_num eqs) -> Forall exact_eq eqs.
Proof.
  induction eqs as [|e rest IH]; intros H; simpl in H.
  - constructor.
  - inversion H as [|x xs Hhead Htail]; subst.
    constructor.
    + destruct e as [[[ma ea] [mx ex]] [mb eb]].
      unfold exact_eq. simpl in Hhead.
      apply residual_zero_correct.
      unfold residual_zero. apply Z.eqb_eq. exact Hhead.
    + apply IH. exact Htail.
Qed.

Lemma residuals_complete : forall eqs,
  Forall exact_eq eqs -> Forall (fun r => r = 0) (residuals_num eqs).
Proof.
  induction eqs as [|e rest IH]; intros H; simpl in H.
  - constructor.
  - inversion H as [|x xs Hhead Htail]; subst.
    constructor.
    + destruct e as [[[ma ea] [mx ex]] [mb eb]].
      unfold exact_eq in Hhead.
      unfold residual_num. simpl. lia.
    + apply IH. exact Htail.
Qed.

Definition residuals_all_zero (eqs : list (dyadic * dyadic * dyadic)) : bool :=
  forallb (fun r => (r =? 0)%Z) (residuals_num eqs).

Theorem residuals_check_sound : forall eqs,
  residuals_all_zero eqs = true -> Forall exact_eq eqs.
Proof.
  intros eqs H. apply residuals_sound.
  unfold residuals_all_zero in H. rewrite forallb_forall in H.
  apply Forall_forall. intros r Hr.
  apply Z.eqb_eq. apply H. exact Hr.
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
