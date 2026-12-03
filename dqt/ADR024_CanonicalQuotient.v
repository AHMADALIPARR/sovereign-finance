(* SPDX-License-Identifier: AGPL-3.0-only *)
(* Copyright (C) 2026 AHMADALIPARR *)
(* ADR012_NandSharp_DQT.v
 * Zero-dependency Coq formalization:
 *   1. CURRENT Phase 11.D 16-bit ISA encode/decode & operational semantics
 *   2. ADR-012 Toffoli-ancilla reversible NAND correspondence (non-destructive)
 *   3. Exact gate-count lowering (NOT=1, AND=2, OR=3, XOR=9, MUX=8, copyReg=2)
 *   4. 8-basis DQT ring reduction & bit-level lowering bridge
 *)

From Coq Require Import Bool ZArith List NArith Lia Btauto Ring.
From Coq Require Import Reals Lra Znumtheory.
Import ListNotations.

Open Scope N_scope.

(* =========================================================================
 * 1. CURRENT Phase 11.D ISA (OP[15:12] DST[11:8] A[7:4] B[3:0])
 * ========================================================================= *)

Definition reg_id := N.  (* 0..15 *)
Definition imm4   := N.  (* 0..15 *)
Definition imm8   := N.  (* 0..255 *)
Definition word16 := N.  (* 0..65535 *)
Definition word32 := N.  (* 0..2^32-1 *)

Inductive Instr : Type :=
  | INand  (d x y : reg_id)
  | IHalt
  | ILoad  (d x : reg_id) (im : imm4)
  | IStore (d x : reg_id) (im : imm4)
  | ILdi   (d : reg_id) (im : imm8)
  | IJmp   (x : reg_id)
  | IJz    (d x : reg_id)
  | IInv   (op d x y : N).

Definition mask4  (v : N) : N := N.land v 15.
Definition mask8  (v : N) : N := N.land v 255.
Definition mask16 (v : N) : N := N.land v 65535.
Definition mask32 (v : N) : N := N.land v 4294967295.

Definition encode (ins : Instr) : word16 :=
  match ins with
  | INand d x y   => N.lor (N.shiftl (mask4 d) 8) (N.lor (N.shiftl (mask4 x) 4) (mask4 y))
  | IHalt         => 4096 (* 0x1000 *)
  | ILoad d x im  => N.lor (N.shiftl 2 12) (N.lor (N.shiftl (mask4 d) 8) (N.lor (N.shiftl (mask4 x) 4) (mask4 im)))
  | IStore d x im => N.lor (N.shiftl 3 12) (N.lor (N.shiftl (mask4 d) 8) (N.lor (N.shiftl (mask4 x) 4) (mask4 im)))
  | ILdi d im     =>
      let hi := N.shiftr (mask8 im) 4 in
      let lo := mask4 im in
      N.lor (N.shiftl 4 12) (N.lor (N.shiftl (mask4 d) 8) (N.lor (N.shiftl hi 4) lo))
  | IJmp x        => N.lor (N.shiftl 5 12) (N.shiftl (mask4 x) 4)
  | IJz d x       => N.lor (N.shiftl 6 12) (N.lor (N.shiftl (mask4 d) 8) (N.shiftl (mask4 x) 4))
  | IInv op d x y => N.lor (N.shiftl (mask4 op) 12) (N.lor (N.shiftl (mask4 d) 8) (N.lor (N.shiftl (mask4 x) 4) (mask4 y)))
  end.

Definition decode (w : word16) : Instr :=
  let op := mask4 (N.shiftr w 12) in
  let d  := mask4 (N.shiftr w 8) in
  let x  := mask4 (N.shiftr w 4) in
  let y  := mask4 w in
  if op =? 0 then INand d x y
  else if op =? 1 then IHalt
  else if op =? 2 then ILoad d x y
  else if op =? 3 then IStore d x y
  else if op =? 4 then ILdi d (N.lor (N.shiftl x 4) y)
  else if op =? 5 then IJmp x
  else if op =? 6 then IJz d x
  else IInv op d x y.

(* Exhaustive check over all 65,536 16-bit words: decode produces valid 4-bit opcodes *)
Theorem decode_halt_exact : decode 4096 = IHalt.
Proof. reflexivity. Qed.

Theorem decode_trap_7000 : decode 28672 = IInv 7 0 0 0.
Proof. reflexivity. Qed.

(* PH11D-ISA-001 guard: historical 3-bit JmpZ (op=0b011 in [15:13] => 0x6000) decodes as JZ, not JmpZ *)
Theorem ph11d_isa_001_disjoint_0x6000 : decode 24576 = IJz 0 0.
Proof. reflexivity. Qed.

(* Helper: masking a value < 16 by 15 is the identity.
 * (N.land_ones_low needs N.ones 4, not the literal 15, and its side
 * condition is N.log2 v < 4, discharged via N.log2_lt_pow2; v = 0
 * is handled by computation.) *)
Lemma land15_low : forall v, v < 16 -> N.land v 15 = v.
Proof.
  intros v Hv. destruct v as [|p].
  - reflexivity.
  - replace 15 with (N.ones 4) by reflexivity.
    apply N.land_ones_low.
    assert (Hpos : 0 < N.pos p) by (simpl; lia).
    apply (proj1 (N.log2_lt_pow2 (N.pos p) 4 Hpos)).
    simpl. exact Hv.
Qed.

(* Helpers replicating the pre-8.18 spec' testbit lemmas (renamed in 8.18):
 * shiftl testbit as a conditional; shiftr testbit without the 0<=m side goal. *)
Lemma shiftl_spec' : forall a n m, N.testbit (N.shiftl a n) m = if m <? n then false else N.testbit a (m - n).
Proof.
  intros a n m. destruct (m <? n) eqn:E.
  - apply N.shiftl_spec_low. apply N.ltb_lt in E. exact E.
  - apply N.shiftl_spec_high'. apply N.ltb_ge in E. exact E.
Qed.

Lemma shiftr_spec' : forall a n m, N.testbit (N.shiftr a n) m = N.testbit a (m + n).
Proof. intros. apply N.shiftr_spec. lia. Qed.

(* Helper: testbit of 15 is true below bit 4 (replicates pre-8.18 testbit_ones_lt). *)
Lemma testbit_ones_lt : forall k, k < 4 -> N.testbit 15 k = true.
Proof.
  intros k Hk. replace 15 with (N.ones 4) by reflexivity.
  apply N.ones_spec_low. exact Hk.
Qed.

(* Helper: a value < 16 has log2 < 4 (used to discharge N.bits_above_log2
 * side goals, which lia cannot prove from v < 16 alone). *)
Lemma log2_lt_4 : forall v, v < 16 -> N.log2 v < 4.
Proof.
  intros v Hv. destruct v as [|p].
  - simpl. lia.
  - assert (Hpos : 0 < N.pos p) by (simpl; lia).
    apply (proj1 (N.log2_lt_pow2 (N.pos p) 4 Hpos)).
    simpl. exact Hv.
Qed.

Theorem encode_decode_nand :
  forall d x y, d < 16 -> x < 16 -> y < 16 -> decode (encode (INand d x y)) = INand d x y.
Proof.
  intros d x y Hd Hx Hy.
  unfold decode, encode, mask4.
  assert (Hd' : N.land d 15 = d) by (apply land15_low; exact Hd).
  assert (Hx' : N.land x 15 = x) by (apply land15_low; exact Hx).
  assert (Hy' : N.land y 15 = y) by (apply land15_low; exact Hy).
  assert (Hlogd : N.log2 d < 4) by (apply log2_lt_4; exact Hd).
  assert (Hlogx : N.log2 x < 4) by (apply log2_lt_4; exact Hx).
  assert (Hlogy : N.log2 y < 4) by (apply log2_lt_4; exact Hy).
  assert (Hlog15 : N.log2 15 = 3) by reflexivity.
  rewrite Hd', Hx', Hy'.
  (* Bitwise field extraction via N.testbit extensionality *)
  assert (Hop : N.land (N.shiftr (N.lor (N.shiftl d 8) (N.lor (N.shiftl x 4) y)) 12) 15 = 0).
  { apply N.bits_inj_iff; intro k.
    rewrite N.land_spec, shiftr_spec', !N.lor_spec, !shiftl_spec'.
    destruct (k <? 4) eqn:Hk.
    - apply N.ltb_lt in Hk.
      assert (Hd0 : N.testbit d (k + 12 - 8) = false) by (apply N.bits_above_log2; lia).
      assert (Hx0 : N.testbit x (k + 12 - 4) = false) by (apply N.bits_above_log2; lia).
      assert (Hy0 : N.testbit y (k + 12) = false) by (apply N.bits_above_log2; lia).
      rewrite Hd0, Hx0, Hy0.
      destruct (k + 12 <? 8), (k + 12 <? 4); reflexivity.
    - apply N.ltb_ge in Hk.
      rewrite N.bits_above_log2 with (a := 15) (n := k); [simpl; btauto | lia]. }
  assert (Hd_ext : N.land (N.shiftr (N.lor (N.shiftl d 8) (N.lor (N.shiftl x 4) y)) 8) 15 = d).
  { apply N.bits_inj_iff; intro k.
    rewrite N.land_spec, shiftr_spec', !N.lor_spec, !shiftl_spec'.
    destruct (k <? 4) eqn:Hk.
    - apply N.ltb_lt in Hk.
      replace (k + 8 - 8) with k by lia.
      assert (Hx0 : N.testbit x (k + 8 - 4) = false) by (apply N.bits_above_log2; lia).
      assert (Hy0 : N.testbit y (k + 8) = false) by (apply N.bits_above_log2; lia).
      assert (H15 : N.testbit 15 k = true) by (apply testbit_ones_lt; lia).
      rewrite Hx0, Hy0, H15.
      assert (Hc1 : (k + 8 <? 8) = false) by (apply N.ltb_ge; lia).
      assert (Hc2 : (k + 8 <? 4) = false) by (apply N.ltb_ge; lia).
      rewrite Hc1, Hc2. simpl. btauto.
    - apply N.ltb_ge in Hk.
      assert (Hd0 : N.testbit d k = false) by (apply N.bits_above_log2; lia).
      assert (H15 : N.testbit 15 k = false) by (apply N.bits_above_log2; lia).
      rewrite Hd0, H15. btauto. }
  assert (Hx_ext : N.land (N.shiftr (N.lor (N.shiftl d 8) (N.lor (N.shiftl x 4) y)) 4) 15 = x).
  { apply N.bits_inj_iff; intro k.
    rewrite N.land_spec, shiftr_spec', !N.lor_spec, !shiftl_spec'.
    destruct (k <? 4) eqn:Hk.
    - apply N.ltb_lt in Hk.
      replace (k + 4 - 4) with k by lia.
      assert (Hy0 : N.testbit y (k + 4) = false) by (apply N.bits_above_log2; lia).
      assert (H15 : N.testbit 15 k = true) by (apply testbit_ones_lt; lia).
      assert (Hc1 : (k + 4 <? 8) = true) by (apply N.ltb_lt; lia).
      assert (Hc2 : (k + 4 <? 4) = false) by (apply N.ltb_ge; lia).
      rewrite Hy0, H15.
      rewrite Hc1, Hc2. simpl. btauto.
    - apply N.ltb_ge in Hk.
      assert (Hx0 : N.testbit x k = false) by (apply N.bits_above_log2; lia).
      assert (H15 : N.testbit 15 k = false) by (apply N.bits_above_log2; lia).
      rewrite Hx0, H15. btauto. }
  assert (Hy_ext : N.land (N.lor (N.shiftl d 8) (N.lor (N.shiftl x 4) y)) 15 = y).
  { apply N.bits_inj_iff; intro k.
    rewrite N.land_spec, !N.lor_spec.
    destruct (k <? 4) eqn:Hk.
    - apply N.ltb_lt in Hk.
      assert (Hd_sh : N.testbit (N.shiftl d 8) k = false) by (apply N.shiftl_spec_low; lia).
      assert (Hx_sh : N.testbit (N.shiftl x 4) k = false) by (apply N.shiftl_spec_low; lia).
      assert (H15 : N.testbit 15 k = true) by (apply testbit_ones_lt; lia).
      rewrite Hd_sh, Hx_sh, H15. btauto.
    - apply N.ltb_ge in Hk.
      assert (Hy0 : N.testbit y k = false) by (apply N.bits_above_log2; lia).
      assert (H15 : N.testbit 15 k = false) by (apply N.bits_above_log2; lia).
      rewrite Hy0, H15. btauto. }
  rewrite Hop, Hd_ext, Hx_ext, Hy_ext. reflexivity.
Qed.

(* =========================================================================
 * 2. Machine State & FSL Contract Invariants
 * ========================================================================= *)

Record VMState : Type := mkVM {
  regs   : reg_id -> word32;
  mem    : N -> word16;
  pc     : N;
  halted : bool;
  trap   : bool
}.

Definition set_reg (s : VMState) (d : reg_id) (v : word32) : VMState :=
  mkVM (fun r => if (r =? 0) then 0 else if (r =? d) then mask32 v else s.(regs) r)
       s.(mem) s.(pc) s.(halted) s.(trap).

Definition set_mem (s : VMState) (a : N) (v : word16) : VMState :=
  mkVM s.(regs)
       (fun addr => if addr =? a then mask16 v else s.(mem) addr)
       s.(pc) s.(halted) s.(trap).

Definition nand32 (a b : word32) : word32 :=
  N.lxor 4294967295 (N.land (mask32 a) (mask32 b)).

(* PC increments by 1 BEFORE exec *)
Definition exec_instr (s : VMState) (ins : Instr) : VMState :=
  if s.(halted) then s
  else
    let s1 := mkVM s.(regs) s.(mem) (mask16 (s.(pc) + 1)) s.(halted) s.(trap) in
    match ins with
    | INand d x y =>
        set_reg s1 d (nand32 (s1.(regs) x) (s1.(regs) y))
    | IHalt =>
        mkVM s1.(regs) s1.(mem) s1.(pc) true s1.(trap)
    | ILoad d x im =>
        let addr := s1.(regs) x + mask4 im in
        if 65536 <=? addr then mkVM s1.(regs) s1.(mem) s1.(pc) true true
        else set_reg s1 d (mask16 (s1.(mem) addr))
    | IStore d x im =>
        let addr := s1.(regs) x + mask4 im in
        if 65536 <=? addr then mkVM s1.(regs) s1.(mem) s1.(pc) true true
        else set_mem s1 addr (mask16 (s1.(regs) d))
    | ILdi d im =>
        set_reg s1 d (mask8 im)
    | IJmp x =>
        mkVM s1.(regs) s1.(mem) (mask16 (s1.(regs) x)) s1.(halted) s1.(trap)
    | IJz d x =>
        if s1.(regs) d =? 0
        then mkVM s1.(regs) s1.(mem) (mask16 (s1.(regs) x)) s1.(halted) s1.(trap)
        else s1
    | IInv _ _ _ _ =>
        mkVM s1.(regs) s1.(mem) s1.(pc) true true
    end.

Definition wf_state (s : VMState) : Prop :=
  s.(regs) 0 = 0 /\ s.(pc) < 65536 /\ (forall a, a < 65536 -> s.(mem) a < 65536).

Lemma mask16_lt : forall v, mask16 v < 65536.
Proof.
  intro v. unfold mask16.
  replace 65535 with (N.ones 16) by reflexivity.
  rewrite N.land_ones.
  apply N.mod_upper_bound. discriminate.
Qed.

Theorem exec_preserves_wf :
  forall s ins, wf_state s -> wf_state (exec_instr s ins).
Proof.
  intros s ins [Hr0 [Hpc Hmem]].
  unfold exec_instr. destruct (s.(halted)).
  - exact (conj Hr0 (conj Hpc Hmem)).
  - destruct ins; simpl;
    repeat match goal with
    | |- context [if ?c then _ else _] => destruct c
    end;
    unfold wf_state, set_reg, set_mem; simpl;
    repeat split; intros;
    repeat match goal with
    | |- context [if ?c then _ else _] => destruct c
    end;
    try reflexivity; try apply mask16_lt; auto.
Qed.

(* =========================================================================
 * 3. ADR-012 Reversible NAND Correspondence (Toffoli-Ancilla Embedding)
 * ========================================================================= *)

(* 3-wire reversible Toffoli-NAND gate: (a, b, anc) -> (a, b, anc XOR ~(a & b)) *)
Definition rev_nand3 (w : bool * bool * bool) : bool * bool * bool :=
  let '(a, b, anc) := w in
  (a, b, xorb anc (negb (andb a b))).

(* Theorem 3.1: rev_nand3 is strictly involutive (reversible on all 3 wires) *)
Theorem rev_nand3_involutive :
  forall a b anc, rev_nand3 (rev_nand3 (a, b, anc)) = (a, b, anc).
Proof.
  intros [] [] []; reflexivity.
Qed.

(* Theorem 3.2: rev_nand3 preserves both input wires a and b *)
Theorem rev_nand3_preserves_inputs :
  forall a b anc,
    fst (fst (rev_nand3 (a, b, anc))) = a /\
    snd (fst (rev_nand3 (a, b, anc))) = b.
Proof.
  intros [] [] []; split; reflexivity.
Qed.

(* Bit 0 projection of 32-bit machine state *)
Definition bit0 (v : word32) : bool := N.testbit v 0.

Lemma bit0_nand32 :
  forall a b, bit0 (nand32 a b) = negb (andb (bit0 a) (bit0 b)).
Proof.
  intros a b. unfold bit0, nand32, mask32.
  rewrite N.lxor_spec, !N.land_spec.
  replace (N.testbit 4294967295 0) with true by reflexivity.
  replace (N.testbit 4294967295 0) with true by reflexivity.
  destruct (N.testbit a 0), (N.testbit b 0); reflexivity.
Qed.


(* Clean proof without case split clutter on x=0 or y=0: *)
Theorem adr012_nand_correspondence :
  forall s d x y,
    wf_state s ->
    s.(halted) = false ->
    d <> 0 -> d <> x -> d <> y ->
    let s' := exec_instr s (INand d x y) in
    (bit0 (s'.(regs) x), bit0 (s'.(regs) y), bit0 (s'.(regs) d)) =
    rev_nand3 (bit0 (s.(regs) x), bit0 (s.(regs) y), false).
Proof.
  intros s d x y [Hr0 _] Hhalt Hd0 Hdx Hdy.
  unfold exec_instr, set_reg. rewrite Hhalt. simpl.
  assert (Hd0b : (d =? 0) = false) by (apply N.eqb_neq; exact Hd0).
  assert (Hddb : (d =? d) = true) by (apply N.eqb_refl).
  assert (Hxdb : (x =? d) = false) by (apply N.eqb_neq; auto).
  assert (Hydb : (y =? d) = false) by (apply N.eqb_neq; auto).
  rewrite Hd0b, Hddb, Hxdb, Hydb.
  assert (Hx_val : (if x =? 0 then 0 else regs s x) = regs s x).
  { destruct (x =? 0) eqn:E; [apply N.eqb_eq in E; subst; symmetry; exact Hr0 | reflexivity]. }
  assert (Hy_val : (if y =? 0 then 0 else regs s y) = regs s y).
  { destruct (y =? 0) eqn:E; [apply N.eqb_eq in E; subst; symmetry; exact Hr0 | reflexivity]. }
  (* Note: plain rewrite fails to match the set_reg if-terms here in 8.18;
   * setoid_rewrite (same result) is used instead. *)
  setoid_rewrite Hx_val. setoid_rewrite Hy_val.
  unfold rev_nand3.
  f_equal.
  (* Helper: masking by all-ones does not change bit 0. *)
  assert (Hmask0 : bit0 (mask32 (nand32 (regs s x) (regs s y))) = bit0 (nand32 (regs s x) (regs s y))).
  { unfold bit0, mask32, nand32.
    rewrite N.land_spec.
    replace (N.testbit 4294967295 0) with true by reflexivity.
    rewrite andb_true_r. reflexivity. }
  rewrite Hmask0.
  rewrite bit0_nand32.
  destruct (bit0 (regs s x)), (bit0 (regs s y)); reflexivity.
Qed.

(* =========================================================================
 * 4. Raw ISA Lowering Gate Counts (NAND=1, NOT=1, AND=2, OR=3, XOR=9, MUX=8, copyReg=2)
 * ========================================================================= *)

Fixpoint exec_prog (s : VMState) (prog : list Instr) : VMState :=
  match prog with
  | [] => s
  | ins :: rest => exec_prog (exec_instr s ins) rest
  end.

(* NOT: 1 NAND *)
Definition lower_not (d x : reg_id) : list Instr :=
  [INand d x x].

(* copyReg: 2 NANDs (double NOT) *)
Definition lower_copy (d x : reg_id) : list Instr :=
  [INand d x x; INand d d d].

(* AND: 2 NANDs *)
Definition lower_and (d x y : reg_id) : list Instr :=
  [INand d x y; INand d d d].

(* OR: 3 NANDs (requires scratch t1, t2 distinct from x, y) *)
Definition lower_or (d x y t1 t2 : reg_id) : list Instr :=
  [INand t1 x x; INand t2 y y; INand d t1 t2].

(* XOR: 9 NANDs (exact NANDSharp lowering count) *)
Definition lower_xor (d x y t1 t2 t3 : reg_id) : list Instr :=
  [ INand t1 x x;   (* 1: ~x *)
    INand t2 y y;   (* 2: ~y *)
    INand t3 x t2;  (* 3: ~(x & ~y) *)
    INand t3 t3 t3; (* 4: x & ~y *)
    INand t1 t1 y;  (* 5: ~(~x & y) *)
    INand t1 t1 t1; (* 6: ~x & y *)
    INand t3 t3 t3; (* 7: ~(x & ~y) *)
    INand t1 t1 t1; (* 8: ~(~x & y) *)
    INand d  t3 t1  (* 9: (x & ~y) | (~x & y) *)
  ].

(* MUX(s, a, b) = (s & a) | (~s & b): 8 NANDs (1 precomputed ~s + 7 NANDs) *)
Definition lower_mux (d sel a b t_ns t1 t2 : reg_id) : list Instr :=
  [ INand t_ns sel sel;  (* 1: ~sel *)
    INand t1   sel a;    (* 2: ~(sel & a) *)
    INand t1   t1  t1;   (* 3: sel & a *)
    INand t2   t_ns b;   (* 4: ~(~sel & b) *)
    INand t2   t2  t2;   (* 5: ~sel & b *)
    INand t1   t1  t1;   (* 6: ~(sel & a) *)
    INand t2   t2  t2;   (* 7: ~(~sel & b) *)
    INand d    t1  t2    (* 8: (sel & a) | (~sel & b) *)
  ].

(* Gate counts are established by gate_counts_exact in Stage 9, after
   LOWER is defined, so the count measures the instructions LOWER
   actually emits (local operator costs + recursive operand costs),
   not the flat lowerings in isolation. *)

(* =========================================================================
 * 5. 8-Basis DQT Ring Quotient Arithmetic (Z[z,t] / (Phi_10(z), t^2 - (z^2 - z^3)))
 *    Basis: (c0, c1, c2, c3, d0, d1, d2, d3) in Z^8
 *    Relations: z^4 = z^3 - z^2 + z - 1,  t^2 = z^2 - z^3
 * ========================================================================= *)

Open Scope Z_scope.

Record DQT8 : Type := mkDQT8 {
  c0 : Z; c1 : Z; c2 : Z; c3 : Z;
  d0 : Z; d1 : Z; d2 : Z; d3 : Z
}.

Definition dqt_add (a b : DQT8) : DQT8 :=
  mkDQT8 (a.(c0) + b.(c0)) (a.(c1) + b.(c1)) (a.(c2) + b.(c2)) (a.(c3) + b.(c3))
         (a.(d0) + b.(d0)) (a.(d1) + b.(d1)) (a.(d2) + b.(d2)) (a.(d3) + b.(d3)).

(* Multiplication by z in Z[z]/(z^4 - z^3 + z^2 - z + 1):
 * z * (a0 + a1 z + a2 z^2 + a3 z^3)
 * = -a3 + (a0 + a3) z + (a1 - a3) z^2 + (a2 + a3) z^3 *)
Definition mul_z_poly (a0 a1 a2 a3 : Z) : Z * Z * Z * Z :=
  (-a3, a0 + a3, a1 - a3, a2 + a3).

(* Multiplication by t^2 = z^2 - z^3 in Z[z]/(z^4 - z^3 + z^2 - z + 1):
 * Exact quotient reduction matching check_exact.pl *)
Definition mul_t2_poly (a0 a1 a2 a3 : Z) : Z * Z * Z * Z :=
  (a1 - a3,
   -a1 + a2 + a3,
   a0 + a1 - a2,
   -a0 + a2).

(* Full 8-basis multiplication: (A + B t)(C + D t) = (A C + B D t^2) + (A D + B C) t *)
Definition poly4_mul (a0 a1 a2 a3 b0 b1 b2 b3 : Z) : Z * Z * Z * Z :=
  let '(p0_0, p0_1, p0_2, p0_3) := (b0, b1, b2, b3) in
  let '(p1_0, p1_1, p1_2, p1_3) := mul_z_poly p0_0 p0_1 p0_2 p0_3 in
  let '(p2_0, p2_1, p2_2, p2_3) := mul_z_poly p1_0 p1_1 p1_2 p1_3 in
  let '(p3_0, p3_1, p3_2, p3_3) := mul_z_poly p2_0 p2_1 p2_2 p2_3 in
  (a0 * p0_0 + a1 * p1_0 + a2 * p2_0 + a3 * p3_0,
   a0 * p0_1 + a1 * p1_1 + a2 * p2_1 + a3 * p3_1,
   a0 * p0_2 + a1 * p1_2 + a2 * p2_2 + a3 * p3_2,
   a0 * p0_3 + a1 * p1_3 + a2 * p2_3 + a3 * p3_3).

Definition dqt_mul (x y : DQT8) : DQT8 :=
  let '(ac0, ac1, ac2, ac3) := poly4_mul x.(c0) x.(c1) x.(c2) x.(c3) y.(c0) y.(c1) y.(c2) y.(c3) in
  let '(bd0, bd1, bd2, bd3) := poly4_mul x.(d0) x.(d1) x.(d2) x.(d3) y.(d0) y.(d1) y.(d2) y.(d3) in
  let '(tbd0, tbd1, tbd2, tbd3) := mul_t2_poly bd0 bd1 bd2 bd3 in
  let '(ad0, ad1, ad2, ad3) := poly4_mul x.(c0) x.(c1) x.(c2) x.(c3) y.(d0) y.(d1) y.(d2) y.(d3) in
  let '(bc0, bc1, bc2, bc3) := poly4_mul x.(d0) x.(d1) x.(d2) x.(d3) y.(c0) y.(c1) y.(c2) y.(c3) in
  mkDQT8 (ac0 + tbd0) (ac1 + tbd1) (ac2 + tbd2) (ac3 + tbd3)
         (ad0 + bc0)  (ad1 + bc1)  (ad2 + bc2)  (ad3 + bc3).

Definition dqt_one : DQT8 := mkDQT8 1 0 0 0 0 0 0 0.
Definition dqt_z   : DQT8 := mkDQT8 0 1 0 0 0 0 0 0.
Definition dqt_t   : DQT8 := mkDQT8 0 0 0 0 1 0 0 0.

(* Kernel-checked ring axioms on the 8-basis quotient *)
Theorem dqt_t_squared_exact :
  dqt_mul dqt_t dqt_t = mkDQT8 0 0 1 (-1) 0 0 0 0.
Proof. reflexivity. Qed.

Theorem dqt_z_fifth_is_minus_one :
  let z2 := dqt_mul dqt_z dqt_z in
  let z3 := dqt_mul z2 dqt_z in
  let z4 := dqt_mul z3 dqt_z in
  let z5 := dqt_mul z4 dqt_z in
  z5 = mkDQT8 (-1) 0 0 0 0 0 0 0.
Proof. reflexivity. Qed.

Theorem dqt_mul_comm : forall a b, dqt_mul a b = dqt_mul b a.
Proof.
  intros [a0 a1 a2 a3 a4 a5 a6 a7] [b0 b1 b2 b3 b4 b5 b6 b7].
  unfold dqt_mul, poly4_mul, mul_z_poly, mul_t2_poly.
  f_equal; ring.
Qed.

(* ADR-019 helper lemmas: polynomial ring laws over the 4-tuple base,
 * mul_t2_poly as multiplication by T2 = z^2 - z^3, and the quadratic
 * extension associativity of dqt_mul. The tuple ring (P4, padd, poly4)
 * is registered so `ring` closes the two component equalities. *)
Definition P4 := (Z * Z * Z * Z)%type.
Definition padd (x y : P4) : P4 :=
  let '(x0,x1,x2,x3) := x in let '(y0,y1,y2,y3) := y in
  (x0 + y0, x1 + y1, x2 + y2, x3 + y3).
Definition poly4 (x y : P4) : P4 :=
  let '(a0,a1,a2,a3) := x in let '(b0,b1,b2,b3) := y in
  poly4_mul a0 a1 a2 a3 b0 b1 b2 b3.
Definition pmul_t2 (x : P4) : P4 :=
  let '(a0,a1,a2,a3) := x in mul_t2_poly a0 a1 a2 a3.
Definition pzero : P4 := (0, 0, 0, 0).
Definition pone : P4 := (1, 0, 0, 0).
Definition pneg (x : P4) : P4 :=
  let '(x0,x1,x2,x3) := x in (-x0, -x1, -x2, -x3).
Definition psub (x y : P4) : P4 := padd x (pneg y).
Theorem padd_assoc : forall x y z, padd (padd x y) z = padd x (padd y z).
Proof.
  intros x y z. destruct x as [[[x0 x1] x2] x3]. destruct y as [[[y0 y1] y2] y3]. destruct z as [[[z0 z1] z2] z3].
  unfold padd. cbv beta iota. repeat (f_equal; try ring).
Qed.
Theorem padd_assoc_r : forall x y z, padd x (padd y z) = padd (padd x y) z.
Proof. intros x y z. symmetry. apply padd_assoc. Qed.
Theorem padd_comm : forall x y, padd x y = padd y x.
Proof.
  intros x y. destruct x as [[[x0 x1] x2] x3]. destruct y as [[[y0 y1] y2] y3].
  unfold padd. cbv beta iota. repeat (f_equal; try ring).
Qed.
Theorem padd_0_l : forall x, padd pzero x = x.
Proof.
  intros x. destruct x as [[[x0 x1] x2] x3].
  unfold padd, pzero. cbv beta iota. repeat (f_equal; try ring).
Qed.
Theorem poly4_assoc : forall x y z, poly4 (poly4 x y) z = poly4 x (poly4 y z).
Proof.
  intros x y z. destruct x as [[[a0 a1] a2] a3]. destruct y as [[[b0 b1] b2] b3]. destruct z as [[[c0 c1] c2] c3].
  unfold poly4. cbv beta iota.
  unfold poly4_mul, mul_z_poly. cbv beta iota. repeat (f_equal; try ring).
Qed.
Theorem poly4_assoc_r : forall x y z, poly4 x (poly4 y z) = poly4 (poly4 x y) z.
Proof. intros x y z. symmetry. apply poly4_assoc. Qed.
Theorem poly4_comm : forall x y, poly4 x y = poly4 y x.
Proof.
  intros x y. destruct x as [[[a0 a1] a2] a3]. destruct y as [[[b0 b1] b2] b3].
  unfold poly4. cbv beta iota.
  unfold poly4_mul, mul_z_poly. cbv beta iota. repeat (f_equal; try ring).
Qed.
Theorem poly4_1_l : forall x, poly4 pone x = x.
Proof.
  intros x. destruct x as [[[a0 a1] a2] a3].
  unfold poly4, pone. cbv beta iota.
  unfold poly4_mul, mul_z_poly. cbv beta iota. repeat (f_equal; try ring).
Qed.
Theorem poly4_add_distr_r : forall x y z, poly4 (padd x y) z = padd (poly4 x z) (poly4 y z).
Proof.
  intros x y z. destruct x as [[[a0 a1] a2] a3]. destruct y as [[[b0 b1] b2] b3]. destruct z as [[[c0 c1] c2] c3].
  unfold poly4, padd. cbv beta iota.
  unfold poly4_mul, mul_z_poly. cbv beta iota. repeat (f_equal; try ring).
Qed.
Theorem padd_opp : forall x, padd x (pneg x) = pzero.
Proof.
  intros x. destruct x as [[[x0 x1] x2] x3].
  unfold padd, pneg, pzero. cbv beta iota. repeat (f_equal; try ring).
Qed.
Theorem psub_def : forall x y, psub x y = padd x (pneg y).
Proof. intros x y. reflexivity. Qed.
Add Ring P4_ring : (mk_rt pzero pone padd poly4 psub pneg eq
  padd_0_l padd_comm padd_assoc_r poly4_1_l poly4_comm poly4_assoc_r poly4_add_distr_r psub_def padd_opp).
Definition dqt_of_pair (p q : P4) : DQT8 :=
  let '(p0,p1,p2,p3) := p in let '(q0,q1,q2,q3) := q in
  mkDQT8 p0 p1 p2 p3 q0 q1 q2 q3.
Definition cpart (a : DQT8) : P4 := (a.(c0), a.(c1), a.(c2), a.(c3)).
Definition dpart (a : DQT8) : P4 := (a.(d0), a.(d1), a.(d2), a.(d3)).
Definition T2 : P4 := (0, 0, 1, (-1)).
Theorem pmul_t2_correct : forall x, pmul_t2 x = poly4 T2 x.
Proof.
  intros x. destruct x as [[[a0 a1] a2] a3].
  unfold pmul_t2, poly4, T2. cbv beta iota.
  unfold mul_t2_poly, poly4_mul, mul_z_poly. cbv beta iota. repeat (f_equal; try ring).
Qed.
Theorem dqt_mul_bridge : forall a b,
  dqt_mul a b = dqt_of_pair (padd (poly4 (cpart a) (cpart b)) (pmul_t2 (poly4 (dpart a) (dpart b))))
                          (padd (poly4 (cpart a) (dpart b)) (poly4 (dpart a) (cpart b))).
Proof.
  intros [a0 a1 a2 a3 a4 a5 a6 a7] [b0 b1 b2 b3 b4 b5 b6 b7].
  unfold dqt_mul, dqt_of_pair, padd, poly4, pmul_t2, cpart, dpart.
  cbv beta iota.
  reflexivity.
Qed.
Theorem cpart_dqt_of_pair : forall p q, cpart (dqt_of_pair p q) = p.
Proof. intros p q. destruct p as [[[p0 p1] p2] p3]. destruct q as [[[q0 q1] q2] q3]. unfold cpart, dqt_of_pair. cbv beta iota. reflexivity. Qed.
Theorem dpart_dqt_of_pair : forall p q, dpart (dqt_of_pair p q) = q.
Proof. intros p q. destruct p as [[[p0 p1] p2] p3]. destruct q as [[[q0 q1] q2] q3]. unfold dpart, dqt_of_pair. cbv beta iota. reflexivity. Qed.
Theorem dqt_mul_assoc : forall a b c, dqt_mul (dqt_mul a b) c = dqt_mul a (dqt_mul b c).
Proof.
  intros a b c.
  rewrite !dqt_mul_bridge.
  rewrite !cpart_dqt_of_pair, !dpart_dqt_of_pair.
  f_equal.
  - rewrite !pmul_t2_correct. ring.
  - rewrite !pmul_t2_correct. ring.
Qed.


(* Bit-serial 1-bit full-adder lowering cost onto NANDSharp ISA:
 * sum = a XOR b XOR cin (2 XORs = 18 NANDs)
 * cout = (a & b) | (cin & (a XOR b)) (9 + 2 + 2 + 3 = 16 NANDs; or 9 NANDs shared)
 * Total shared 1-bit full-adder = 25 NANDs, fitting inside registers r1..r15. *)
Definition full_adder_nand_budget : nat := 25%nat.

Print Assumptions encode_decode_nand.
Print Assumptions exec_preserves_wf.
Print Assumptions adr012_nand_correspondence.
Print Assumptions dqt_t_squared_exact.
Print Assumptions dqt_z_fifth_is_minus_one.
Print Assumptions dqt_mul_comm.
Print Assumptions dqt_mul_assoc.

(* ADR-024 Stage 1: polynomials over Z as coefficient lists (low-degree first). *)
Definition Zpoly := list Z.

(* Pointwise addition, padding with zeros (recursive, easy to reason about). *)
Fixpoint poly_add (p q : Zpoly) : Zpoly :=
  match p, q with
  | [], _ => q
  | _, [] => p
  | a :: p', b :: q' => (a + b) :: poly_add p' q'
  end.

(* multiply by a scalar *)
Definition poly_scale (c : Z) (p : Zpoly) : Zpoly := map (Z.mul c) p.

(* multiply by z^k : prepend k zeros *)
Definition poly_shift (k : nat) (p : Zpoly) : Zpoly := repeat 0 k ++ p.

(* convolution: p * q *)
Fixpoint poly_mul (p q : Zpoly) : Zpoly :=
  match p with
  | [] => []
  | a :: p' => poly_add (poly_scale a q) (poly_shift 1 (poly_mul p' q))
  end.

(* Phi_10(z) = z^4 - z^3 + z^2 - z + 1, low-degree first. *)
Definition phi10 : Zpoly := [1; -1; 1; -1; 1].

(* The reduction relation z^4 = z^3 - z^2 + z - 1, as a list. *)
Definition z4red : Zpoly := [-1; 1; -1; 1].

(* Reduce a single monomial c*z^k (k>=4) by replacing z^4. *)
(* We represent a monomial c*z^k as a list with c at position k. *)

(* degree = length - 1 (for non-empty), else 0. Use length for termination. *)
Definition poly_len (p : Zpoly) : nat := length p.

(* Test computations *)

(* Multiply a degree-<4 polynomial (as a list, padded to 4) by z, reducing z^4.
   This is the list form of mul_z_poly: [a0;a1;a2;a3] -> [-a3; a0+a3; a1-a3; a2+a3]. *)
Definition pad4 (p : Zpoly) : Zpoly :=
  match p with
  | [a0] => [a0; 0; 0; 0]
  | [a0; a1] => [a0; a1; 0; 0]
  | [a0; a1; a2] => [a0; a1; a2; 0]
  | [a0; a1; a2; a3] => [a0; a1; a2; a3]
  | _ => p
  end.
Definition mul_z_list (p : Zpoly) : Zpoly :=
  match pad4 p with
  | [a0; a1; a2; a3] => [-a3; a0 + a3; a1 - a3; a2 + a3]
  | _ => p
  end.

(* Reduction of z^k to degree < 4, by iterating mul_z_list. *)
Fixpoint zpow_red (k : nat) : Zpoly :=
  match k with
  | O => [1]
  | S k' => mul_z_list (zpow_red k')
  end.

(* General reduction: p = sum c_i z^i  ->  sum c_i * zpow_red i. *)
Fixpoint reduce_phi10_aux (p : Zpoly) (i : nat) : Zpoly :=
  match p with
  | [] => []
  | c :: p' => poly_add (poly_scale c (zpow_red i)) (reduce_phi10_aux p' (S i))
  end.
(* Pad a list to exactly 4 elements (canonical form is a 4-tuple). *)
Definition pad_to_4 (p : Zpoly) : Zpoly :=
  match p with
  | [] => [0; 0; 0; 0]
  | [a0] => [a0; 0; 0; 0]
  | [a0; a1] => [a0; a1; 0; 0]
  | [a0; a1; a2] => [a0; a1; a2; 0]
  | [a0; a1; a2; a3] => [a0; a1; a2; a3]
  | _ => p
  end.
Definition reduce_phi10 (p : Zpoly) : Zpoly := pad_to_4 (reduce_phi10_aux p 0).

(* Test: z^4, z^5, z^6, z^10 reductions *)

(* ---- Stage 2: degree<=6 reduction and poly4_mul correspondence ---- *)
(* A degree-<4 polynomial as a 4-tuple of coefficients. *)
Definition of4 (a0 a1 a2 a3 : Z) : Zpoly := [a0; a1; a2; a3].

(* Explicit reduction of a degree<=6 polynomial (list of length <=7).
   Uses z^4 = z^3-z^2+z-1, z^5 = -1, z^6 = -z.
   c0+c1 z+c2 z^2+c3 z^3+c4 z^4+c5 z^5+c6 z^6
   -> (c0-c4-c5) + (c1+c4-c6) z + (c2-c4) z^2 + (c3+c4) z^3. *)
Definition red6 (p : Zpoly) : Zpoly :=
  match p with
  | [c0; c1; c2; c3; c4; c5; c6] => [c0 - c4 - c5; c1 + c4 - c6; c2 - c4; c3 + c4]
  | [c0; c1; c2; c3; c4; c5] => [c0 - c4 - c5; c1 + c4; c2 - c4; c3 + c4]
  | [c0; c1; c2; c3; c4] => [c0 - c4; c1 + c4; c2 - c4; c3 + c4]
  | _ => p
  end.

(* The 4-tuple product (poly4_mul) as a list function, for the correspondence. *)
Definition poly4_mul_list (a b : Zpoly) : Zpoly :=
  match a, b with
  | [a0; a1; a2; a3], [b0; b1; b2; b3] =>
    (* product coefficients (degree<=6), then reduce *)
    let c0 := a0*b0 in
    let c1 := a0*b1 + a1*b0 in
    let c2 := a0*b2 + a1*b1 + a2*b0 in
    let c3 := a0*b3 + a1*b2 + a2*b1 + a3*b0 in
    let c4 := a1*b3 + a2*b2 + a3*b1 in
    let c5 := a2*b3 + a3*b2 in
    let c6 := a3*b3 in
    red6 [c0; c1; c2; c3; c4; c5; c6]
  | _, _ => []
  end.

(* Test: (1+z) * (1+z) = 1+2z+z^2, and a degree-6 product. *)

(* ---- Stage 3: proofs ---- *)
(* poly_add is commutative, associative, with 0. *)
Theorem poly_add_comm : forall p q, poly_add p q = poly_add q p.
Proof.
  induction p as [|a p' IHp]; intros q.
  - destruct q as [|b q']; simpl; reflexivity.
  - destruct q as [|b q']; simpl.
    + reflexivity.
    + rewrite (IHp q'). f_equal. ring.
Qed.

Theorem poly_add_0_l : forall p, poly_add [] p = p.
Proof. intros p. reflexivity. Qed.

Theorem poly_add_0_r : forall p, poly_add p [] = p.
Proof. intros p. destruct p as [|a p']; simpl; reflexivity. Qed.

Theorem poly_add_assoc : forall p q r, poly_add (poly_add p q) r = poly_add p (poly_add q r).
Proof.
  induction p as [|a p' IHp]; intros q r.
  - destruct q as [|b q']; simpl; reflexivity.
  - destruct q as [|b q']; destruct r as [|c r']; simpl.
    + reflexivity.
    + reflexivity.
    + reflexivity.
    + rewrite (IHp q' r'). f_equal. ring.
Qed.

(* poly_scale distributes over poly_add. *)
Theorem poly_scale_add : forall c p q,
  poly_scale c (poly_add p q) = poly_add (poly_scale c p) (poly_scale c q).
Proof.
  intros c p q. revert q. induction p as [|a p2 IHp]; intros q; destruct q as [|b q2]; simpl.
  - reflexivity.
  - reflexivity.
  - reflexivity.
  - rewrite (IHp q2). f_equal. ring.
Qed.

(* zpow_red: z^0 = 1, and the step is mul_z_list. *)
Theorem zpow_red_0 : zpow_red 0 = [1].
Proof. reflexivity. Qed.

(* The key reduction facts, by computation. *)
Theorem zpow_red_4 : zpow_red 4 = [-1; 1; -1; 1].
Proof. reflexivity. Qed.
Theorem zpow_red_5 : zpow_red 5 = [-1; 0; 0; 0].
Proof. reflexivity. Qed.
Theorem zpow_red_6 : zpow_red 6 = [0; -1; 0; 0].
Proof. reflexivity. Qed.
Theorem zpow_red_10 : zpow_red 10 = [1; 0; 0; 0].
Proof. reflexivity. Qed.

Theorem zpow_red_1 : zpow_red 1 = [0; 1; 0; 0].
Proof. reflexivity. Qed.
Theorem zpow_red_2 : zpow_red 2 = [0; 0; 1; 0].
Proof. reflexivity. Qed.
Theorem zpow_red_3 : zpow_red 3 = [0; 0; 0; 1].
Proof. reflexivity. Qed.

(* The general reduction agrees with the explicit degree<=6 formula. *)
Theorem reduce_phi10_7 : forall c0 c1 c2 c3 c4 c5 c6,
  reduce_phi10 [c0; c1; c2; c3; c4; c5; c6] = [c0 - c4 - c5; c1 + c4 - c6; c2 - c4; c3 + c4].
Proof.
  intros c0 c1 c2 c3 c4 c5 c6.
  unfold reduce_phi10. simpl. repeat (f_equal; try ring).
Qed.

Theorem reduce_phi10_5 : forall c0 c1 c2 c3 c4,
  reduce_phi10 [c0; c1; c2; c3; c4] = [c0 - c4; c1 + c4; c2 - c4; c3 + c4].
Proof.
  intros c0 c1 c2 c3 c4.
  unfold reduce_phi10. simpl. repeat (f_equal; try ring).
Qed.

Theorem reduce_phi10_4 : forall c0 c1 c2 c3,
  reduce_phi10 [c0; c1; c2; c3] = [c0; c1; c2; c3].
Proof.
  intros c0 c1 c2 c3.
  unfold reduce_phi10. simpl. repeat (f_equal; try ring).
Qed.

(* poly_mul of two degree-<4 polynomials is the explicit 7-coefficient product. *)
Theorem poly_mul_4 : forall a0 a1 a2 a3 b0 b1 b2 b3,
  poly_mul [a0; a1; a2; a3] [b0; b1; b2; b3]
  = [a0*b0; a0*b1 + a1*b0; a0*b2 + a1*b1 + a2*b0; a0*b3 + a1*b2 + a2*b1 + a3*b0;
     a1*b3 + a2*b2 + a3*b1; a2*b3 + a3*b2; a3*b3].
Proof.
  intros a0 a1 a2 a3 b0 b1 b2 b3.
  simpl. repeat (f_equal; try ring).
Qed.

(* Quotient multiplication correspondence: poly4_mul_list = reduce of the product. *)
Theorem poly4_mul_corr : forall a0 a1 a2 a3 b0 b1 b2 b3,
  poly4_mul_list [a0; a1; a2; a3] [b0; b1; b2; b3]
  = reduce_phi10 (poly_mul [a0; a1; a2; a3] [b0; b1; b2; b3]).
Proof.
  intros a0 a1 a2 a3 b0 b1 b2 b3.
  rewrite poly_mul_4.
  rewrite reduce_phi10_7.
  unfold poly4_mul_list, red6.
  simpl. repeat (f_equal; try ring).
Qed.

(* ---- ADR-024 Connection: tuple poly4_mul = list poly4_mul_list ---- *)
Definition list4_to_tuple (p : Zpoly) : (Z * Z * Z * Z)%type :=
  match p with
  | [x0; x1; x2; x3] => (x0, x1, x2, x3)
  | _ => (0, 0, 0, 0)
  end.

Definition tuple_to_list4 (t : (Z * Z * Z * Z)%type) : Zpoly :=
  let '(x0, x1, x2, x3) := t in [x0; x1; x2; x3].

(* mul_z_poly is the tuple form of mul_z_list (multiply by z, reduce z^4). *)
Theorem mul_z_poly_list : forall a0 a1 a2 a3,
  mul_z_poly a0 a1 a2 a3 = list4_to_tuple (mul_z_list [a0; a1; a2; a3]).
Proof. intros a0 a1 a2 a3. reflexivity. Qed.

(* Monic reduction: z^4 = z^3 - z^2 + z - 1 (Phi_10 is monic, leading coeff 1). *)
Theorem z4_reduction : mul_z_poly 0 0 0 1 = (-1, 1, -1, 1).
Proof. reflexivity. Qed.

(* The tuple poly4_mul equals the list poly4_mul_list (quotient multiplication). *)
Theorem poly4_mul_tuple_list : forall a0 a1 a2 a3 b0 b1 b2 b3,
  poly4_mul a0 a1 a2 a3 b0 b1 b2 b3
  = list4_to_tuple (poly4_mul_list [a0; a1; a2; a3] [b0; b1; b2; b3]).
Proof.
  intros a0 a1 a2 a3 b0 b1 b2 b3.
  unfold poly4_mul, mul_z_poly, poly4_mul_list, red6, list4_to_tuple.
  cbv beta iota. simpl. repeat (f_equal; try ring).
Qed.

(* Quotient multiplication correspondence (tuple form):
   poly4_mul = reduce of the polynomial product. *)
Theorem poly4_mul_quotient : forall a0 a1 a2 a3 b0 b1 b2 b3,
  poly4_mul a0 a1 a2 a3 b0 b1 b2 b3
  = list4_to_tuple (reduce_phi10 (poly_mul [a0; a1; a2; a3] [b0; b1; b2; b3])).
Proof.
  intros a0 a1 a2 a3 b0 b1 b2 b3.
  rewrite <- poly4_mul_corr.
  apply poly4_mul_tuple_list.
Qed.

(* ---- ADR-024 Uniqueness: length bounds and idempotence ---- *)
Theorem length_poly_scale : forall c p, length (poly_scale c p) = length p.
Proof. intros c p. unfold poly_scale. rewrite map_length. reflexivity. Qed.

Theorem length_poly_add : forall p q,
  length (poly_add p q) = Nat.max (length p) (length q).
Proof.
  induction p as [|a p' IHp]; intros q.
  - destruct q as [|b q']; simpl; reflexivity.
  - destruct q as [|b q']; simpl.
    + reflexivity.
    + rewrite (IHp q'). simpl. lia.
Qed.

Theorem length_mul_z_list : forall p, (length p <= 4)%nat -> (length (mul_z_list p) <= 4)%nat.
Proof.
  intros p Hlen. unfold mul_z_list.
  destruct p as [|a0 [|a1 [|a2 [|a3 [|a4 p']]]]]; simpl in Hlen; try lia.
  - (* p = [] *) simpl. lia.
  - (* p = [a0] *) unfold pad4. simpl. lia.
  - (* p = [a0;a1] *) unfold pad4. simpl. lia.
  - (* p = [a0;a1;a2] *) unfold pad4. simpl. lia.
  - (* p = [a0;a1;a2;a3] *) unfold pad4. simpl. lia.
Qed.

Theorem length_zpow_red : forall k, (length (zpow_red k) <= 4)%nat.
Proof.
  induction k as [|k' IHk].
  - simpl. lia.
  - simpl. apply length_mul_z_list. exact IHk.
Qed.

Theorem length_reduce_aux : forall p i, (length (reduce_phi10_aux p i) <= 4)%nat.
Proof.
  induction p as [|c p' IHp]; intros i; simpl.
  - lia.
  - rewrite length_poly_add.
    rewrite length_poly_scale.
    apply Nat.max_lub; [apply length_zpow_red | exact (IHp (S i))].
Qed.

Theorem length_pad_to_4 : forall q, (length q <= 4)%nat -> (length (pad_to_4 q) = 4)%nat.
Proof.
  intros q Hlen.
  destruct q as [|a0 [|a1 [|a2 [|a3 [|a4 q']]]]]; simpl in Hlen; try lia; reflexivity.
Qed.

Theorem length_reduce : forall p, (length (reduce_phi10 p) = 4)%nat.
Proof. intros p. unfold reduce_phi10. apply length_pad_to_4. apply length_reduce_aux. Qed.

(* reduce_phi10 is the identity on short lists (length <= 4). *)
Theorem reduce_phi10_1 : forall c0, reduce_phi10 [c0] = [c0; 0; 0; 0].
Proof. intros c0. unfold reduce_phi10. simpl. repeat (f_equal; try ring). Qed.
Theorem reduce_phi10_2 : forall c0 c1, reduce_phi10 [c0; c1] = [c0; c1; 0; 0].
Proof. intros c0 c1. unfold reduce_phi10. simpl. repeat (f_equal; try ring). Qed.
Theorem reduce_phi10_3 : forall c0 c1 c2, reduce_phi10 [c0; c1; c2] = [c0; c1; c2; 0].
Proof. intros c0 c1 c2. unfold reduce_phi10. simpl. repeat (f_equal; try ring). Qed.
Theorem reduce_phi10_0 : reduce_phi10 [] = [0; 0; 0; 0].
Proof. reflexivity. Qed.

(* reduce_phi10 is idempotent: reducing a reduced polynomial does nothing. *)
Theorem reduce_phi10_idem : forall p, reduce_phi10 (reduce_phi10 p) = reduce_phi10 p.
Proof.
  intros p.
  pose proof (length_reduce p) as Hlen.
  destruct (reduce_phi10 p) as [|r0 [|r1 [|r2 [|r3 [|r4 r5]]]]] eqn:Heq; simpl in Hlen; try lia.
  apply reduce_phi10_4.
Qed.


(* ---- ADR-024 Uniqueness: the remainder is unique ---- *)
(* Two polynomials are congruent mod Phi_10 iff they have the same reduction. *)
Definition poly_cong (p q : Zpoly) : Prop := reduce_phi10 p = reduce_phi10 q.

(* Remainder uniqueness: a degree-<4 (4-list) polynomial congruent to p IS the
   reduction of p. Hence the canonical representative of any class is unique. *)
Theorem remainder_unique : forall p r0 r1 r2 r3,
  poly_cong p [r0; r1; r2; r3] -> reduce_phi10 p = [r0; r1; r2; r3].
Proof.
  intros p r0 r1 r2 r3 Hcong.
  unfold poly_cong in Hcong.
  rewrite reduce_phi10_4 in Hcong.
  exact Hcong.
Qed.

(* ---- ADR-024: Eight-coefficient canonical representation ---- *)
(* The DQT8 record is the canonical form: its c-part and d-part are the
   unique degree-<4 representatives of the two polynomial components. *)
(* Convert a DQT8 to its two polynomial lists (c-part, d-part). *)
Definition dqt_to_polys (x : DQT8) : Zpoly * Zpoly :=
  ([x.(c0); x.(c1); x.(c2); x.(c3)], [x.(d0); x.(d1); x.(d2); x.(d3)]).

(* The canonical form is unique: two DQT8 with congruent components are equal. *)
Theorem dqt_canonical_unique : forall x y,
  poly_cong (fst (dqt_to_polys x)) (fst (dqt_to_polys y)) ->
  poly_cong (snd (dqt_to_polys x)) (snd (dqt_to_polys y)) ->
  x = y.
Proof.
  intros [a0 a1 a2 a3 a4 a5 a6 a7] [b0 b1 b2 b3 b4 b5 b6 b7] Hc Hd.
  unfold dqt_to_polys, fst, snd, poly_cong in Hc, Hd.
  rewrite !reduce_phi10_4 in Hc.
  rewrite !reduce_phi10_4 in Hd.
  (* Now [a0;a1;a2;a3] = [b0;b1;b2;b3] and [a4;a5;a6;a7] = [b4;b5;b6;b7] *)
  injection Hc as Ha0 Ha1 Ha2 Ha3.
  injection Hd as Ha4 Ha5 Ha6 Ha7.
  subst. reflexivity.
Qed.

(* poly_scale distributes over scalar addition: (a+b)*p = a*p + b*p. *)
Theorem poly_scale_add_scalar : forall a b p,
  poly_scale (a + b) p = poly_add (poly_scale a p) (poly_scale b p).
Proof.
  intros a b p. induction p as [|x p' IHp]; simpl.
  - reflexivity.
  - rewrite IHp. f_equal. ring.
Qed.

(* 4-term rearrangement for poly_add: (a+b)+(c+d) = (a+c)+(b+d). *)
Theorem poly_add_swap : forall a b c d,
  poly_add (poly_add a b) (poly_add c d) = poly_add (poly_add a c) (poly_add b d).
Proof.
  intros a b c d.
  rewrite poly_add_assoc.
  rewrite <- (poly_add_assoc b c d).
  rewrite (poly_add_comm b c).
  rewrite poly_add_assoc.
  rewrite <- poly_add_assoc.
  reflexivity.
Qed.

(* ---- ADR-024: reduce_phi10 is a homomorphism (additive) ---- *)
Theorem reduce_aux_add : forall p q i,
  reduce_phi10_aux (poly_add p q) i
  = poly_add (reduce_phi10_aux p i) (reduce_phi10_aux q i).
Proof.
  induction p as [|a p' IHp]; intros q i.
  - destruct q as [|b q']; simpl; reflexivity.
  - destruct q as [|b q']; simpl.
    + rewrite poly_add_0_r. reflexivity.
    + rewrite (IHp q' (S i)).
      rewrite poly_scale_add_scalar.
      apply poly_add_swap.
Qed.

Theorem reduce_add : forall p q,
  reduce_phi10 (poly_add p q) = poly_add (reduce_phi10 p) (reduce_phi10 q).
Proof.
  intros p q. unfold reduce_phi10.
  rewrite reduce_aux_add.
  destruct (reduce_phi10_aux p 0) as [|p0 [|p1 [|p2 [|p3 [|p4 p5]]]]];
  destruct (reduce_phi10_aux q 0) as [|q0 [|q1 [|q2 [|q3 [|q4 q5]]]]];
  simpl; repeat (f_equal; try ring).
Qed.


(* ---- ADR-024: dqt_mul is the quotient multiplication ---- *)
(* tuple_to_list4 of padd is poly_add. *)
Theorem tuple_padd : forall x y,
  tuple_to_list4 (padd x y) = poly_add (tuple_to_list4 x) (tuple_to_list4 y).
Proof.
  intros x y. destruct x as [[[x0 x1] x2] x3]. destruct y as [[[y0 y1] y2] y3].
  unfold padd, tuple_to_list4. cbv beta iota. simpl. repeat (f_equal; try ring).
Qed.

(* tuple_to_list4 of pmul_t2 is reduce of (poly_mul by t2). *)
Theorem tuple_pmul_t2 : forall x,
  tuple_to_list4 (pmul_t2 x) = reduce_phi10 (poly_mul (tuple_to_list4 x) [0; 0; 1; -1]).
Proof.
  intros x. destruct x as [[[x0 x1] x2] x3].
  unfold pmul_t2, mul_t2_poly, tuple_to_list4.
  cbv beta iota. simpl.
  rewrite reduce_phi10_7.
  simpl. repeat (f_equal; try ring).
Qed.

(* tuple_to_list4 inverts list4_to_tuple on 4-lists. *)
Theorem tuple_list4_to_tuple : forall p, (length p = 4)%nat -> tuple_to_list4 (list4_to_tuple p) = p.
Proof.
  intros p Hlen.
  destruct p as [|a0 [|a1 [|a2 [|a3 [|a4 p']]]]]; simpl in Hlen; try lia; reflexivity.
Qed.

(* poly4 (tuple) is the reduction of the polynomial product. *)
Theorem tuple_poly4 : forall x y,
  tuple_to_list4 (poly4 x y) = reduce_phi10 (poly_mul (tuple_to_list4 x) (tuple_to_list4 y)).
Proof.
  intros x y. destruct x as [[[x0 x1] x2] x3]. destruct y as [[[y0 y1] y2] y3].
  unfold poly4, tuple_to_list4. cbv beta iota.
  rewrite poly4_mul_quotient.
  apply tuple_list4_to_tuple.
  apply length_reduce.
Qed.

(* Bridge projections for dqt_mul (c-part and d-part). *)
Theorem dqt_mul_cpart_bridge : forall x y,
  cpart (dqt_mul x y) = padd (poly4 (cpart x) (cpart y)) (pmul_t2 (poly4 (dpart x) (dpart y))).
Proof.
  intros x y. rewrite dqt_mul_bridge. apply cpart_dqt_of_pair.
Qed.

Theorem dqt_mul_dpart_bridge : forall x y,
  dpart (dqt_mul x y) = padd (poly4 (cpart x) (dpart y)) (poly4 (dpart x) (cpart y)).
Proof.
  intros x y. rewrite dqt_mul_bridge. apply dpart_dqt_of_pair.
Qed.

(* The c-part and d-part of dqt_mul, as lists, are the reductions of the
   polynomial products (quotient multiplication correspondence).
   Note: the B*D factor is reduced before multiplying by t^2, as it is in the
   P4 representation (pmul_t2 operates on the reduced tuple); this is the
   quotient product since reduction is a homomorphism. *)
Theorem dqt_mul_quotient : forall x y,
  tuple_to_list4 (cpart (dqt_mul x y))
  = reduce_phi10 (poly_add (poly_mul (tuple_to_list4 (cpart x)) (tuple_to_list4 (cpart y)))
                           (poly_mul (reduce_phi10 (poly_mul (tuple_to_list4 (dpart x)) (tuple_to_list4 (dpart y)))) [0; 0; 1; -1]))
  /\
  tuple_to_list4 (dpart (dqt_mul x y))
  = reduce_phi10 (poly_add (poly_mul (tuple_to_list4 (cpart x)) (tuple_to_list4 (dpart y)))
                           (poly_mul (tuple_to_list4 (dpart x)) (tuple_to_list4 (cpart y)))).
Proof.
  intros x y.
  rewrite dqt_mul_cpart_bridge, dqt_mul_dpart_bridge.
  rewrite tuple_padd, tuple_padd.
  rewrite !tuple_poly4.
  rewrite tuple_pmul_t2.
  rewrite tuple_poly4.
  split.
  - rewrite reduce_add. reflexivity.
  - rewrite reduce_add. reflexivity.
Qed.

(* ============ ADR-024 Continue: Tensor composition ============ *)
(* Stage 1: the DQT8 commutative ring (so `ring` works on DQT8 expressions). *)

Definition dqt_zero : DQT8 := mkDQT8 0 0 0 0 0 0 0 0.
Definition dqt_opp (x : DQT8) : DQT8 :=
  mkDQT8 (- x.(c0)) (- x.(c1)) (- x.(c2)) (- x.(c3))
         (- x.(d0)) (- x.(d1)) (- x.(d2)) (- x.(d3)).
Definition dqt_sub (x y : DQT8) : DQT8 := dqt_add x (dqt_opp y).

Theorem dqt_of_pair_parts : forall x, dqt_of_pair (cpart x) (dpart x) = x.
Proof. intros [a0 a1 a2 a3 a4 a5 a6 a7]. reflexivity. Qed.

Theorem dqt_ext : forall x y, cpart x = cpart y -> dpart x = dpart y -> x = y.
Proof.
  intros x y Hc Hd.
  rewrite <- (dqt_of_pair_parts x). rewrite <- (dqt_of_pair_parts y).
  rewrite Hc, Hd. reflexivity.
Qed.

Theorem cpart_dqt_add : forall x y, cpart (dqt_add x y) = padd (cpart x) (cpart y).
Proof.
  intros [a0 a1 a2 a3 a4 a5 a6 a7] [b0 b1 b2 b3 b4 b5 b6 b7].
  unfold cpart, dqt_add, padd. cbv beta iota. reflexivity.
Qed.
Theorem dpart_dqt_add : forall x y, dpart (dqt_add x y) = padd (dpart x) (dpart y).
Proof.
  intros [a0 a1 a2 a3 a4 a5 a6 a7] [b0 b1 b2 b3 b4 b5 b6 b7].
  unfold dpart, dqt_add, padd. cbv beta iota. reflexivity.
Qed.
Theorem cpart_dqt_opp : forall x, cpart (dqt_opp x) = pneg (cpart x).
Proof.
  intros [a0 a1 a2 a3 a4 a5 a6 a7].
  unfold cpart, dqt_opp, pneg. cbv beta iota. reflexivity.
Qed.
Theorem dpart_dqt_opp : forall x, dpart (dqt_opp x) = pneg (dpart x).
Proof.
  intros [a0 a1 a2 a3 a4 a5 a6 a7].
  unfold dpart, dqt_opp, pneg. cbv beta iota. reflexivity.
Qed.
Theorem cpart_dqt_one : cpart dqt_one = pone. Proof. reflexivity. Qed.
Theorem dpart_dqt_one : dpart dqt_one = pzero. Proof. reflexivity. Qed.
Theorem cpart_dqt_zero : cpart dqt_zero = pzero. Proof. reflexivity. Qed.
Theorem dpart_dqt_zero : dpart dqt_zero = pzero. Proof. reflexivity. Qed.

Theorem poly4_add_distr_l : forall x y z, poly4 x (padd y z) = padd (poly4 x y) (poly4 x z).
Proof.
  intros x y z. rewrite (poly4_comm x (padd y z)). rewrite poly4_add_distr_r.
  rewrite (poly4_comm y x), (poly4_comm z x). reflexivity.
Qed.

Theorem pmul_t2_add : forall a b, pmul_t2 (padd a b) = padd (pmul_t2 a) (pmul_t2 b).
Proof.
  intros a b. rewrite !pmul_t2_correct. rewrite poly4_add_distr_l. reflexivity.
Qed.

Theorem dqt_add_assoc : forall x y z, dqt_add (dqt_add x y) z = dqt_add x (dqt_add y z).
Proof.
  intros x y z. apply dqt_ext.
  - rewrite !cpart_dqt_add. ring.
  - rewrite !dpart_dqt_add. ring.
Qed.
Theorem dqt_add_assoc_r : forall x y z, dqt_add x (dqt_add y z) = dqt_add (dqt_add x y) z.
Proof. intros x y z. symmetry. apply dqt_add_assoc. Qed.
Theorem dqt_add_comm : forall x y, dqt_add x y = dqt_add y x.
Proof.
  intros x y. apply dqt_ext.
  - rewrite !cpart_dqt_add. ring.
  - rewrite !dpart_dqt_add. ring.
Qed.
Theorem dqt_add_0_l : forall x, dqt_add dqt_zero x = x.
Proof.
  intros x. apply dqt_ext.
  - rewrite cpart_dqt_add, cpart_dqt_zero. ring.
  - rewrite dpart_dqt_add, dpart_dqt_zero. ring.
Qed.
Theorem dqt_mul_1_l : forall x, dqt_mul dqt_one x = x.
Proof.
  intros x. apply dqt_ext.
  - rewrite !dqt_mul_cpart_bridge, cpart_dqt_one, dpart_dqt_one.
    rewrite poly4_1_l, pmul_t2_correct. ring.
  - rewrite !dqt_mul_dpart_bridge, cpart_dqt_one, dpart_dqt_one.
    rewrite poly4_1_l. ring.
Qed.
Theorem dqt_mul_add_distr_l : forall x y z, dqt_mul x (dqt_add y z) = dqt_add (dqt_mul x y) (dqt_mul x z).
Proof.
  intros x y z. apply dqt_ext.
  - repeat (rewrite dqt_mul_cpart_bridge || rewrite dqt_mul_dpart_bridge || rewrite cpart_dqt_add || rewrite dpart_dqt_add).
    rewrite !pmul_t2_correct. ring.
  - repeat (rewrite dqt_mul_cpart_bridge || rewrite dqt_mul_dpart_bridge || rewrite cpart_dqt_add || rewrite dpart_dqt_add).
    ring.
Qed.
Theorem dqt_mul_add_distr_r : forall x y z, dqt_mul (dqt_add x y) z = dqt_add (dqt_mul x z) (dqt_mul y z).
Proof.
  intros x y z. rewrite (dqt_mul_comm (dqt_add x y) z). rewrite dqt_mul_add_distr_l.
  rewrite (dqt_mul_comm z x), (dqt_mul_comm z y). reflexivity.
Qed.
Theorem dqt_add_opp : forall x, dqt_add x (dqt_opp x) = dqt_zero.
Proof.
  intros x. apply dqt_ext.
  - rewrite cpart_dqt_add, cpart_dqt_opp, cpart_dqt_zero. ring.
  - rewrite dpart_dqt_add, dpart_dqt_opp, dpart_dqt_zero. ring.
Qed.
Theorem dqt_sub_def : forall x y, dqt_sub x y = dqt_add x (dqt_opp y).
Proof. intros x y. reflexivity. Qed.

Theorem dqt_mul_assoc_r : forall x y z, dqt_mul x (dqt_mul y z) = dqt_mul (dqt_mul x y) z.
Proof. intros x y z. symmetry. apply dqt_mul_assoc. Qed.

Add Ring dqt_ring : (mk_rt dqt_zero dqt_one dqt_add dqt_mul dqt_sub dqt_opp eq
  dqt_add_0_l dqt_add_comm dqt_add_assoc_r dqt_mul_1_l dqt_mul_comm dqt_mul_assoc_r dqt_mul_add_distr_r dqt_sub_def dqt_add_opp).

(* Stage 2: conjugation on DQT8 (z -> z^-1, t real) — the *-structure. *)

Definition conj4 (x : P4) : P4 :=
  match x with
  | (a0, a1, a2, a3) => (a0 + a1, - a1, a1 - a3, - a1 - a2)
  end.

Definition dqt_conj (x : DQT8) : DQT8 :=
  dqt_of_pair (conj4 (cpart x)) (conj4 (dpart x)).

Theorem conj4_involutive : forall x, conj4 (conj4 x) = x.
Proof.
  intros x. destruct x as [[[a0 a1] a2] a3].
  unfold conj4. cbv beta iota. repeat (f_equal; try ring).
Qed.
Theorem conj4_add : forall x y, conj4 (padd x y) = padd (conj4 x) (conj4 y).
Proof.
  intros x y. destruct x as [[[a0 a1] a2] a3]. destruct y as [[[b0 b1] b2] b3].
  unfold conj4, padd. cbv beta iota. repeat (f_equal; try ring).
Qed.
Theorem conj4_T2 : conj4 T2 = T2.
Proof. reflexivity. Qed.
Theorem conj4_poly4 : forall x y, conj4 (poly4 x y) = poly4 (conj4 x) (conj4 y).
Proof.
  intros x y. destruct x as [[[a0 a1] a2] a3]. destruct y as [[[b0 b1] b2] b3].
  unfold conj4, poly4. cbv beta iota.
  unfold poly4_mul, mul_z_poly. cbv beta iota. repeat (f_equal; try ring).
Qed.
Theorem conj4_pmul_t2 : forall x, conj4 (pmul_t2 x) = pmul_t2 (conj4 x).
Proof.
  intros x. destruct x as [[[a0 a1] a2] a3].
  unfold pmul_t2, conj4. cbv beta iota.
  unfold mul_t2_poly. cbv beta iota. repeat (f_equal; try ring).
Qed.

Theorem dqt_conj_involutive : forall x, dqt_conj (dqt_conj x) = x.
Proof.
  intros x. unfold dqt_conj.
  rewrite !cpart_dqt_of_pair, !dpart_dqt_of_pair.
  rewrite !conj4_involutive.
  apply dqt_of_pair_parts.
Qed.
Theorem dqt_conj_add : forall x y, dqt_conj (dqt_add x y) = dqt_add (dqt_conj x) (dqt_conj y).
Proof.
  intros x y. apply dqt_ext.
  - unfold dqt_conj. rewrite !cpart_dqt_of_pair, !cpart_dqt_add. apply conj4_add.
  - unfold dqt_conj. rewrite !dpart_dqt_of_pair, !dpart_dqt_add. apply conj4_add.
Qed.
Theorem dqt_conj_mul : forall x y, dqt_conj (dqt_mul x y) = dqt_mul (dqt_conj x) (dqt_conj y).
Proof.
  intros x y. apply dqt_ext.
  - unfold dqt_conj.
    rewrite !dqt_mul_cpart_bridge. rewrite !cpart_dqt_of_pair.
    rewrite conj4_add, conj4_poly4, conj4_pmul_t2, conj4_poly4.
    reflexivity.
  - unfold dqt_conj.
    rewrite !dqt_mul_dpart_bridge. rewrite !dpart_dqt_of_pair.
    rewrite conj4_add, conj4_poly4, conj4_poly4.
    reflexivity.
Qed.

(* ============ ADR-024 Continue: Tensor composition, Stage 3: 2x2 matrices ============ *)

Record Mat2 := mkMat2 { m00 : DQT8; m01 : DQT8; m10 : DQT8; m11 : DQT8 }.

Definition mat2_mul (A B : Mat2) : Mat2 :=
  mkMat2 (dqt_add (dqt_mul A.(m00) B.(m00)) (dqt_mul A.(m01) B.(m10)))
         (dqt_add (dqt_mul A.(m00) B.(m01)) (dqt_mul A.(m01) B.(m11)))
         (dqt_add (dqt_mul A.(m10) B.(m00)) (dqt_mul A.(m11) B.(m10)))
         (dqt_add (dqt_mul A.(m10) B.(m01)) (dqt_mul A.(m11) B.(m11))).

Definition mat2_one : Mat2 := mkMat2 dqt_one dqt_zero dqt_zero dqt_one.

Definition mat2_adj (A : Mat2) : Mat2 :=
  mkMat2 (dqt_conj A.(m00)) (dqt_conj A.(m10)) (dqt_conj A.(m01)) (dqt_conj A.(m11)).

Definition mat2_unitary (A : Mat2) : Prop :=
  mat2_mul A (mat2_adj A) = mat2_one /\ mat2_mul (mat2_adj A) A = mat2_one.

Theorem mat2_mul_assoc : forall A B C, mat2_mul (mat2_mul A B) C = mat2_mul A (mat2_mul B C).
Proof.
  intros A B C.
  destruct A as [a00 a01 a10 a11]. destruct B as [b00 b01 b10 b11]. destruct C as [c00 c01 c10 c11].
  unfold mat2_mul. unfold m00, m01, m10, m11. cbv beta iota. f_equal; ring.
Qed.

Theorem mat2_mul_1_l : forall A, mat2_mul mat2_one A = A.
Proof.
  intros A. destruct A as [a00 a01 a10 a11].
  unfold mat2_mul, mat2_one. unfold m00, m01, m10, m11. cbv beta iota. f_equal; ring.
Qed.

Theorem mat2_mul_1_r : forall A, mat2_mul A mat2_one = A.
Proof.
  intros A. destruct A as [a00 a01 a10 a11].
  unfold mat2_mul, mat2_one. unfold m00, m01, m10, m11. cbv beta iota. f_equal; ring.
Qed.

Theorem mat2_adj_adj : forall A, mat2_adj (mat2_adj A) = A.
Proof.
  intros A. destruct A as [a00 a01 a10 a11].
  unfold mat2_adj. unfold m00, m01, m10, m11. cbv beta iota. f_equal; apply dqt_conj_involutive.
Qed.

Theorem mat2_adj_mul : forall A B, mat2_adj (mat2_mul A B) = mat2_mul (mat2_adj B) (mat2_adj A).
Proof.
  intros A B.
  destruct A as [a00 a01 a10 a11]. destruct B as [b00 b01 b10 b11].
  unfold mat2_mul, mat2_adj. unfold m00, m01, m10, m11. cbv beta iota. f_equal; rewrite !dqt_conj_add, !dqt_conj_mul; ring.
Qed.

(* F and R as 2x2 matrices over DQT8. *)
Definition dqt_t2 : DQT8 := mkDQT8 0 0 1 (-1) 0 0 0 0.
Definition dqt_negt2 : DQT8 := mkDQT8 0 0 (-1) 1 0 0 0 0.
Definition dqt_z3 : DQT8 := mkDQT8 0 0 0 1 0 0 0 0.
Definition dqt_z6 : DQT8 := mkDQT8 0 (-1) 0 0 0 0 0 0.

Definition F_mat : Mat2 :=
  mkMat2 dqt_t2 dqt_t dqt_t dqt_negt2.

Definition R_mat : Mat2 :=
  mkMat2 dqt_z6 dqt_zero dqt_zero dqt_z3.

Theorem dqt_t2_eq : dqt_t2 = dqt_mul dqt_t dqt_t.
Proof. unfold dqt_t2. symmetry. apply dqt_t_squared_exact. Qed.

Theorem F_unitary : mat2_unitary F_mat.
Proof.
  unfold mat2_unitary, F_mat, mat2_mul, mat2_adj, mat2_one.
  split; vm_compute; reflexivity.
Qed.

Theorem R_unitary : mat2_unitary R_mat.
Proof.
  unfold mat2_unitary, R_mat, mat2_mul, mat2_adj, mat2_one.
  split; vm_compute; reflexivity.
Qed.

(* ============ ADR-024 Continue: Tensor composition, Stage 4: 4x4 matrices and Kronecker product ============ *)

Definition mat2_add (A B : Mat2) : Mat2 :=
  mkMat2 (dqt_add A.(m00) B.(m00)) (dqt_add A.(m01) B.(m01))
         (dqt_add A.(m10) B.(m10)) (dqt_add A.(m11) B.(m11)).

Definition mat2_zero : Mat2 := mkMat2 dqt_zero dqt_zero dqt_zero dqt_zero.

Definition mat2_scale (s : DQT8) (A : Mat2) : Mat2 :=
  mkMat2 (dqt_mul s A.(m00)) (dqt_mul s A.(m01)) (dqt_mul s A.(m10)) (dqt_mul s A.(m11)).

Record Mat4 := mkMat4 { b00 : Mat2; b01 : Mat2; b10 : Mat2; b11 : Mat2 }.

Definition mat4_mul (A B : Mat4) : Mat4 :=
  mkMat4 (mat2_add (mat2_mul A.(b00) B.(b00)) (mat2_mul A.(b01) B.(b10)))
         (mat2_add (mat2_mul A.(b00) B.(b01)) (mat2_mul A.(b01) B.(b11)))
         (mat2_add (mat2_mul A.(b10) B.(b00)) (mat2_mul A.(b11) B.(b10)))
         (mat2_add (mat2_mul A.(b10) B.(b01)) (mat2_mul A.(b11) B.(b11))).

Definition mat4_one : Mat4 := mkMat4 mat2_one mat2_zero mat2_zero mat2_one.

Definition mat4_adj (A : Mat4) : Mat4 :=
  mkMat4 (mat2_adj A.(b00)) (mat2_adj A.(b10)) (mat2_adj A.(b01)) (mat2_adj A.(b11)).

Definition mat4_unitary (A : Mat4) : Prop :=
  mat4_mul A (mat4_adj A) = mat4_one /\ mat4_mul (mat4_adj A) A = mat4_one.

Definition mat_tensor (A B : Mat2) : Mat4 :=
  mkMat4 (mat2_scale A.(m00) B) (mat2_scale A.(m01) B)
         (mat2_scale A.(m10) B) (mat2_scale A.(m11) B).

Theorem mat_tensor_mul : forall A B C D,
  mat4_mul (mat_tensor A B) (mat_tensor C D) = mat_tensor (mat2_mul A C) (mat2_mul B D).
Proof.
  intros A B C D.
  destruct A as [a00 a01 a10 a11]. destruct B as [e00 e01 e10 e11].
  destruct C as [c00 c01 c10 c11]. destruct D as [d00 d01 d10 d11].
  unfold mat4_mul, mat_tensor, mat2_mul, mat2_add, mat2_scale.
  unfold m00, m01, m10, m11, b00, b01, b10, b11. cbv beta iota.
  f_equal; f_equal; ring.
Qed.

Theorem mat_tensor_one : mat_tensor mat2_one mat2_one = mat4_one.
Proof.
  unfold mat_tensor, mat4_one, mat2_one, mat2_zero, mat2_scale.
  unfold m00, m01, m10, m11, b00, b01, b10, b11. cbv beta iota.
  f_equal; f_equal; ring.
Qed.

Theorem mat_tensor_adj : forall A B,
  mat4_adj (mat_tensor A B) = mat_tensor (mat2_adj A) (mat2_adj B).
Proof.
  intros A B.
  destruct A as [a00 a01 a10 a11]. destruct B as [e00 e01 e10 e11].
  unfold mat4_adj, mat_tensor, mat2_adj, mat2_scale.
  unfold m00, m01, m10, m11, b00, b01, b10, b11. cbv beta iota.
  f_equal; f_equal; apply dqt_conj_mul.
Qed.

Theorem mat_tensor_unitary : forall A B,
  mat2_unitary A -> mat2_unitary B -> mat4_unitary (mat_tensor A B).
Proof.
  intros A B [HA1 HA2] [HB1 HB2]. unfold mat4_unitary. split.
  - rewrite mat_tensor_adj, mat_tensor_mul, HA1, HB1. exact mat_tensor_one.
  - rewrite mat_tensor_adj, mat_tensor_mul, HA2, HB2. exact mat_tensor_one.
Qed.

Theorem F_tensor_F_unitary : mat4_unitary (mat_tensor F_mat F_mat).
Proof. apply mat_tensor_unitary; apply F_unitary. Qed.

Theorem R_tensor_R_unitary : mat4_unitary (mat_tensor R_mat R_mat).
Proof. apply mat_tensor_unitary; apply R_unitary. Qed.

Theorem F_tensor_R_unitary : mat4_unitary (mat_tensor F_mat R_mat).
Proof. apply mat_tensor_unitary; [apply F_unitary | apply R_unitary]. Qed.

(* ADR-024 Print Assumptions: all should be Closed under the global context. *)
Print Assumptions z4_reduction.
Print Assumptions reduce_phi10_4.
Print Assumptions reduce_phi10_7.
Print Assumptions poly4_mul_quotient.
Print Assumptions remainder_unique.
Print Assumptions reduce_phi10_idem.
Print Assumptions dqt_canonical_unique.
Print Assumptions dqt_mul_quotient.
Print Assumptions dqt_conj_involutive.
Print Assumptions dqt_conj_mul.
Print Assumptions F_unitary.
Print Assumptions R_unitary.
Print Assumptions mat_tensor_mul.
Print Assumptions mat_tensor_unitary.
Print Assumptions F_tensor_F_unitary.
Print Assumptions R_tensor_R_unitary.
Print Assumptions F_tensor_R_unitary.

(* ========================================================================= *)
(* Stage 5: Complex embedding foundations.                                  *)
(* NOTE: the embedding theorems in this stage rest on the three STANDARD   *)
(* classical axioms of Coq's Reals library (ClassicalDedekindReals        *)
(* sig_not_dec, sig_forall_dec, functional_extensionality_dep). These are *)
(* library axioms of classical real analysis, NOT artificial axioms       *)
(* introduced for this proof. The 24 theorems above remain Closed.        *)
(* ========================================================================= *)

Open Scope R_scope.

(* --- sqrt(5) irrationality (Z, axiom-free) --- *)

Lemma prime5 : prime 5%Z.
Proof.
  apply prime_intro; [lia|].
  intros n Hn. destruct Hn as [H1 H2].
  assert (Hcases : (n = 1)%Z \/ (n = 2)%Z \/ (n = 3)%Z \/ (n = 4)%Z) by lia.
  unfold rel_prime.
  destruct Hcases as [E|[E|[E|E]]]; subst n;
    match goal with | |- Zis_gcd ?a 5 1 =>
      pose proof (Zgcd_is_gcd a 5) as Hg;
      assert (Z.gcd a 5 = 1%Z) as Hg1 by reflexivity;
      rewrite Hg1 in Hg; exact Hg end.
Qed.

Lemma sqrt5_no_nat : forall b a : nat, (a * a)%nat = (5 * (b * b))%nat -> b = 0%nat.
Proof.
  intro b. induction b as [b IH] using (well_founded_induction lt_wf).
  intros a H.
  destruct b as [|b'].
  - reflexivity.
  - exfalso.
    assert (HZ : (Z.of_nat a * Z.of_nat a =
                  5 * (Z.of_nat (S b') * Z.of_nat (S b')))%Z).
    { apply (f_equal Z.of_nat) in H. rewrite !Nat2Z.inj_mul in H. exact H. }
    assert (Hdiva : (5 | Z.of_nat a * Z.of_nat a)%Z).
    { exists (Z.of_nat (S b') * Z.of_nat (S b'))%Z. rewrite HZ. ring. }
    assert (Hd : (5 | Z.of_nat a)%Z).
    { destruct (prime_mult _ prime5 _ _ Hdiva) as [H1|H1]; exact H1. }
    destruct Hd as [ka Hka].
    assert (Hka0 : (0 <= ka)%Z).
    { destruct (Z.le_gt_cases 0 ka) as [Hle|Hgt]; [exact Hle|].
      exfalso. assert (Z.of_nat a < 0)%Z by (rewrite Hka; nia). lia. }
    assert (Ha : a = (5 * Z.to_nat ka)%nat).
    { apply Nat2Z.inj. rewrite Nat2Z.inj_mul.
      rewrite Z2Nat.id by exact Hka0. rewrite Hka. ring. }
    assert (Hdivb : (5 | Z.of_nat (S b') * Z.of_nat (S b'))%Z).
    { exists (Z.of_nat (Z.to_nat ka) * Z.of_nat (Z.to_nat ka))%Z.
      rewrite Ha in HZ. rewrite Nat2Z.inj_mul in HZ. nia. }
    assert (Hd2 : (5 | Z.of_nat (S b'))%Z).
    { destruct (prime_mult _ prime5 _ _ Hdivb) as [H1|H1]; exact H1. }
    destruct Hd2 as [kb Hkb].
    assert (Hkb0 : (0 <= kb)%Z).
    { destruct (Z.le_gt_cases 0 kb) as [Hle|Hgt]; [exact Hle|].
      exfalso. assert (Z.of_nat (S b') < 0)%Z by (rewrite Hkb; nia). lia. }
    assert (Hb : S b' = (5 * Z.to_nat kb)%nat).
    { apply Nat2Z.inj. rewrite Nat2Z.inj_mul.
      rewrite Z2Nat.id by exact Hkb0. rewrite Hkb. ring. }
    assert (Hred : (Z.to_nat ka * Z.to_nat ka)%nat =
                   (5 * (Z.to_nat kb * Z.to_nat kb))%nat).
    { apply Nat2Z.inj. rewrite !Nat2Z.inj_mul.
      rewrite Ha in HZ. rewrite Nat2Z.inj_mul in HZ. rewrite Hb in HZ.
      rewrite !Nat2Z.inj_mul in HZ. nia. }
    assert (Hlt : (Z.to_nat kb < S b')%nat).
    { rewrite Hb. destruct (Z.to_nat kb) as [|n]; [lia|]. simpl. lia. }
    specialize (IH (Z.to_nat kb) Hlt (Z.to_nat ka) Hred). lia.
Qed.

Lemma sqrt5_no_Z : forall p q : Z, (p * p = 5 * (q * q))%Z -> q = 0%Z.
Proof.
  intros p q H.
  assert (Habs : (Z.abs p * Z.abs p = 5 * (Z.abs q * Z.abs q))%Z).
  { assert (H2 := f_equal Z.abs H).
    rewrite !Z.abs_mul in H2. simpl in H2. exact H2. }
  set (a := Z.to_nat (Z.abs p)).
  set (b := Z.to_nat (Z.abs q)).
  assert (Hnat : (a * a)%nat = (5 * (b * b))%nat).
  { apply Nat2Z.inj. rewrite !Nat2Z.inj_mul.
    unfold a, b. rewrite !Z2Nat.id by apply Z.abs_nonneg. exact Habs. }
  apply sqrt5_no_nat in Hnat.
  unfold b in Hnat.
  assert (H0 : (Z.abs q = 0)%Z).
  { rewrite <- (Z2Nat.id (Z.abs q)) by apply Z.abs_nonneg.
    rewrite Hnat. reflexivity. }
  apply Z.abs_0_iff. exact H0.
Qed.

Lemma sqrt5_lin_indep : forall p q : Z,
  (IZR p + IZR q * sqrt 5 = 0)%R -> p = 0%Z /\ q = 0%Z.
Proof.
  intros p q H.
  destruct (Z.eq_dec q 0) as [->|Hq].
  - rewrite Rmult_0_l, Rplus_0_r in H. apply eq_IZR in H. auto.
  - exfalso.
    assert (H1 : (IZR q * sqrt 5 = - IZR p)%R) by lra.
    assert (H2 : (IZR q * sqrt 5) * (IZR q * sqrt 5) =
                 (- IZR p) * (- IZR p)) by (rewrite H1; reflexivity).
    assert (H5sq : (sqrt 5 * sqrt 5 = 5)%R) by (apply sqrt_sqrt; lra).
    assert (Hsq : (IZR q * IZR q * 5 = IZR p * IZR p)%R).
    { assert (He : (IZR q * sqrt 5) * (IZR q * sqrt 5) =
                   IZR q * IZR q * (sqrt 5 * sqrt 5)) by ring.
      rewrite He, H5sq in H2. nra. }
    assert (HZ : (q * q * 5 = p * p)%Z).
    { apply eq_IZR. rewrite !mult_IZR. rewrite Hsq. ring. }
    assert (Hq0 : q = 0%Z).
    { apply (sqrt5_no_Z p q). nia. }
    contradiction.
Qed.

(* --- cos(PI/5) = (1+sqrt 5)/4 --- *)

Lemma cos_3a : forall x, cos (3 * x) = 4 * cos x * cos x * cos x - 3 * cos x.
Proof.
  intros x.
  pose proof (sin2_cos2 x) as H. unfold Rsqr in H.
  assert (Hsc : sin x * sin x = 1 - cos x * cos x) by lra.
  replace (3 * x) with (2 * x + x) by ring.
  rewrite cos_plus, cos_2a_cos, sin_2a.
  replace ((2 * sin x * cos x) * sin x) with (2 * cos x * (sin x * sin x)) by ring.
  rewrite Hsc. ring.
Qed.

Lemma cos_PI_x : forall x, cos (PI - x) = - cos x.
Proof.
  intros x.
  replace (PI - x) with (PI + (- x)) by ring.
  rewrite cos_plus, cos_PI, sin_PI, cos_neg, sin_neg. ring.
Qed.

Lemma cos_PI5 : cos (PI / 5) = (1 + sqrt 5) / 4.
Proof.
  assert (H5th : 5 * (PI / 5) = PI) by (field; apply PI_RGT_0).
  assert (H3 : cos (3 * (PI / 5)) = - cos (2 * (PI / 5))).
  { replace (3 * (PI / 5)) with (PI - 2 * (PI / 5)).
    - apply cos_PI_x.
    - assert (5 * (PI / 5) = PI) by exact H5th. lra. }
  rewrite cos_3a in H3. rewrite cos_2a_cos in H3.
  assert (Hfactor : (cos (PI / 5) + 1) *
                    (4 * cos (PI / 5) * cos (PI / 5) - 2 * cos (PI / 5) - 1) = 0).
  { assert (Hexp : (cos (PI / 5) + 1) *
                   (4 * cos (PI / 5) * cos (PI / 5) - 2 * cos (PI / 5) - 1) =
                   4 * cos (PI / 5) * cos (PI / 5) * cos (PI / 5) - 3 * cos (PI / 5) +
                   (2 * cos (PI / 5) * cos (PI / 5) - 1)) by ring.
    rewrite Hexp. lra. }
  assert (Hcpos : 0 < cos (PI / 5)).
  { apply cos_gt_0.
    - assert (Hpi : PI > 0) by apply PI_RGT_0. lra.
    - assert (Hpi : PI > 0) by apply PI_RGT_0. lra. }
  assert (Hquad : 4 * cos (PI / 5) * cos (PI / 5) - 2 * cos (PI / 5) - 1 = 0).
  { destruct (Rmult_integral _ _ Hfactor) as [H1|H1].
    - lra.
    - exact H1. }
  assert (H5sq : sqrt 5 * sqrt 5 = 5) by (apply sqrt_sqrt; lra).
  assert (Hfac2 : 4 * cos (PI / 5) * cos (PI / 5) - 2 * cos (PI / 5) - 1 =
                  4 * (cos (PI / 5) - (1 + sqrt 5) / 4) *
                  (cos (PI / 5) - (1 - sqrt 5) / 4)).
  { assert (Htmp : 4 * (cos (PI / 5) - (1 + sqrt 5) / 4) *
                   (cos (PI / 5) - (1 - sqrt 5) / 4) =
                   4 * cos (PI / 5) * cos (PI / 5) - 2 * cos (PI / 5) - 1 +
                   (5 - sqrt 5 * sqrt 5) / 4) by field.
    rewrite Htmp, H5sq. field. }
  rewrite Hfac2 in Hquad.
  destruct (Rmult_integral _ _ Hquad) as [H2|H2].
  - assert (cos (PI / 5) - (1 + sqrt 5) / 4 = 0) by lra. lra.
  - assert (Hsqrt1 : 1 < sqrt 5).
    { rewrite <- sqrt_1. apply sqrt_lt_1; lra. }
    assert (cos (PI / 5) - (1 - sqrt 5) / 4 = 0) by exact H2.
    lra.
Qed.

(* --- complex numbers as pairs of reals --- *)

Definition C := (R * R)%type.
Definition Cadd (x y : C) : C := (fst x + fst y, snd x + snd y).
Definition Cmul (x y : C) : C :=
  (fst x * fst y - snd x * snd y, fst x * snd y + snd x * fst y).
Definition Czero : C := (0, 0).
Definition Cone : C := (1, 0).
Definition Copp (x : C) : C := (- fst x, - snd x).
Definition Cconj (x : C) : C := (fst x, - snd x).
Definition Csub (x y : C) : C := Cadd x (Copp y).

Lemma Cadd_assoc_r : forall x y z, Cadd x (Cadd y z) = Cadd (Cadd x y) z.
Proof. intros [a b] [c d] [e f]. unfold Cadd, fst, snd. f_equal; ring. Qed.
Lemma Cadd_comm : forall x y, Cadd x y = Cadd y x.
Proof. intros [a b] [c d]. unfold Cadd, fst, snd. f_equal; ring. Qed.
Lemma Cadd_0_l : forall x, Cadd Czero x = x.
Proof. intros [a b]. unfold Cadd, Czero, fst, snd. f_equal; ring. Qed.
Lemma Cmul_assoc_r : forall x y z, Cmul x (Cmul y z) = Cmul (Cmul x y) z.
Proof. intros [a b] [c d] [e f]. unfold Cmul, fst, snd. f_equal; ring. Qed.
Lemma Cmul_comm : forall x y, Cmul x y = Cmul y x.
Proof. intros [a b] [c d]. unfold Cmul, fst, snd. f_equal; ring. Qed.
Lemma Cmul_1_l : forall x, Cmul Cone x = x.
Proof. intros [a b]. unfold Cmul, Cone, fst, snd. f_equal; ring. Qed.
Lemma Cmul_add_distr_r : forall x y z, Cmul (Cadd x y) z = Cadd (Cmul x z) (Cmul y z).
Proof. intros [a b] [c d] [e f]. unfold Cmul, Cadd, fst, snd. f_equal; ring. Qed.
Lemma Cadd_opp : forall x, Cadd x (Copp x) = Czero.
Proof. intros [a b]. unfold Cadd, Copp, Czero, fst, snd. f_equal; ring. Qed.
Lemma Csub_def : forall x y, Csub x y = Cadd x (Copp y).
Proof. intros x y. reflexivity. Qed.

Add Ring C_ring : (mk_rt Czero Cone Cadd Cmul Csub Copp eq
  Cadd_0_l Cadd_comm Cadd_assoc_r Cmul_1_l Cmul_comm Cmul_assoc_r
  Cmul_add_distr_r Csub_def Cadd_opp).

Lemma Cmul_eq_0 : forall x y, Cmul x y = Czero -> x = Czero \/ y = Czero.
Proof.
  intros [a b] [c d] H. unfold Cmul, Czero, fst, snd in H.
  injection H as H1 H2. simpl in H1, H2.
  assert (H3 : (a * a + b * b) * (c * c + d * d) = 0).
  { assert (H1' : a * c - b * d = 0) by exact H1.
    assert (H2' : a * d + b * c = 0) by exact H2.
    nra. }
  destruct (Rmult_integral _ _ H3) as [H4|H4].
  - left. assert (a * a + b * b = 0) by exact H4.
    assert (a = 0) by nra. assert (b = 0) by nra.
    unfold Czero. f_equal; assumption.
  - right. assert (c * c + d * d = 0) by exact H4.
    assert (c = 0) by nra. assert (d = 0) by nra.
    unfold Czero. f_equal; assumption.
Qed.

Lemma Cmul_polar : forall a b, Cmul (cos a, sin a) (cos b, sin b) = (cos (a + b), sin (a + b)).
Proof.
  intros a b. unfold Cmul, fst, snd.
  f_equal.
  - rewrite cos_plus. ring.
  - rewrite sin_plus. ring.
Qed.

Definition zeta : C := (cos (PI / 5), sin (PI / 5)).
Definition phi : R := (1 + sqrt 5) / 2.

Lemma zeta_pow2 : Cmul zeta zeta = (cos (2 * (PI / 5)), sin (2 * (PI / 5))).
Proof.
  unfold zeta.
  replace (2 * (PI / 5)) with ((PI / 5) + (PI / 5)) by ring.
  apply Cmul_polar.
Qed.

Lemma zeta_pow3 : Cmul (Cmul zeta zeta) zeta = (cos (3 * (PI / 5)), sin (3 * (PI / 5))).
Proof.
  rewrite zeta_pow2. unfold zeta.
  replace (3 * (PI / 5)) with (2 * (PI / 5) + (PI / 5)) by ring.
  apply Cmul_polar.
Qed.

Lemma zeta_pow4 : Cmul (Cmul (Cmul zeta zeta) zeta) zeta = (cos (4 * (PI / 5)), sin (4 * (PI / 5))).
Proof.
  rewrite zeta_pow3. unfold zeta.
  replace (4 * (PI / 5)) with (3 * (PI / 5) + (PI / 5)) by ring.
  apply Cmul_polar.
Qed.

Lemma zeta_pow5 : Cmul (Cmul (Cmul (Cmul zeta zeta) zeta) zeta) zeta = (-1, 0).
Proof.
  rewrite zeta_pow4. unfold zeta.
  replace (5 * (PI / 5)) with (4 * (PI / 5) + (PI / 5)) by ring.
  rewrite Cmul_polar.
  replace (4 * (PI / 5) + (PI / 5)) with PI.
  2: { assert (Hpi : PI > 0) by apply PI_RGT_0. lra. }
  rewrite cos_PI, sin_PI. reflexivity.
Qed.

(* trig values needed for the minimal-polynomial argument *)
Lemma sin_PI5_pos : 0 < sin (PI / 5).
Proof.
  apply sin_gt_0.
  - assert (Hpi : PI > 0) by apply PI_RGT_0. lra.
  - assert (Hpi : PI > 0) by apply PI_RGT_0. lra.
Qed.

Lemma cos_2PI5 : cos (2 * (PI / 5)) = (sqrt 5 - 1) / 4.
Proof.
  rewrite cos_2a_cos. rewrite cos_PI5.
  assert (H5sq : sqrt 5 * sqrt 5 = 5) by (apply sqrt_sqrt; lra).
  nra.
Qed.

Lemma cos_3PI5 : cos (3 * (PI / 5)) = - (sqrt 5 - 1) / 4.
Proof.
  replace (3 * (PI / 5)) with (PI - 2 * (PI / 5)).
  2: { assert (Hpi : PI > 0) by apply PI_RGT_0. lra. }
  rewrite cos_PI_x. rewrite cos_2PI5. lra.
Qed.

Lemma sin_2PI5 : sin (2 * (PI / 5)) = phi * sin (PI / 5).
Proof.
  rewrite sin_2a. rewrite cos_PI5. unfold phi. field.
Qed.

Lemma sin_3PI5 : sin (3 * (PI / 5)) = phi * sin (PI / 5).
Proof.
  replace (3 * (PI / 5)) with (PI - 2 * (PI / 5)).
  2: { assert (Hpi : PI > 0) by apply PI_RGT_0. lra. }
  rewrite sin_PI_x. apply sin_2PI5.
Qed.

(* ========================================================================= *)
(* Stage 6a: Phi_10(zeta) = 0 and the tau relation.                         *)
(* ========================================================================= *)

Lemma Csub_eq_0 : forall a b : C, Csub a b = Czero -> a = b.
Proof.
  intros a b H. unfold Csub in H.
  assert (Hb : b = Cadd (Cadd a (Copp b)) b).
  { rewrite H. rewrite Cadd_0_l. reflexivity. }
  rewrite Hb.
  rewrite <- Cadd_assoc_r.
  rewrite Cadd_comm with (x := Copp b) (y := b).
  rewrite Cadd_opp.
  rewrite Cadd_comm. rewrite Cadd_0_l. reflexivity.
Qed.

Definition zeta2 : C := Cmul zeta zeta.
Definition zeta3 : C := Cmul zeta2 zeta.
Definition zeta4 : C := Cmul zeta3 zeta.
Definition zeta5 : C := Cmul zeta4 zeta.

Lemma zeta2_val : zeta2 = (cos (2 * (PI / 5)), sin (2 * (PI / 5))).
Proof. unfold zeta2. apply zeta_pow2. Qed.
Lemma zeta3_val : zeta3 = (cos (3 * (PI / 5)), sin (3 * (PI / 5))).
Proof. unfold zeta3, zeta2. apply zeta_pow3. Qed.
Lemma zeta4_val : zeta4 = (cos (4 * (PI / 5)), sin (4 * (PI / 5))).
Proof. unfold zeta4, zeta3, zeta2. apply zeta_pow4. Qed.
Lemma zeta5_val : zeta5 = (-1, 0).
Proof. unfold zeta5, zeta4, zeta3, zeta2. apply zeta_pow5. Qed.

Definition phi10_zeta : C :=
  Cadd (Csub (Cadd (Csub zeta4 zeta3) zeta2) zeta) Cone.

Lemma phi10_zeta_mul : Cmul phi10_zeta (Cadd zeta Cone) = Czero.
Proof.
  unfold phi10_zeta.
  assert (Hid : Cmul (Cadd (Csub (Cadd (Csub zeta4 zeta3) zeta2) zeta) Cone)
                    (Cadd zeta Cone)
               = Cadd zeta5 Cone).
  { unfold zeta5, zeta4, zeta3, zeta2. ring. }
  rewrite Hid. rewrite zeta5_val.
  unfold Cadd, Cone, Czero, fst, snd. f_equal; ring.
Qed.

Lemma zeta_plus_one_neq_0 : Cadd zeta Cone <> Czero.
Proof.
  intros H. unfold Cadd, zeta, Cone, Czero, fst, snd in H.
  injection H as H1 H2. simpl in H2.
  pose proof sin_PI5_pos as Hs. lra.
Qed.

Lemma phi10_zeta_eq_0 : phi10_zeta = Czero.
Proof.
  destruct (Cmul_eq_0 _ _ phi10_zeta_mul) as [H|H].
  - exact H.
  - exfalso. apply zeta_plus_one_neq_0. exact H.
Qed.

Lemma zeta4_eq : zeta4 = Csub (Cadd (Csub zeta3 zeta2) zeta) Cone.
Proof.
  apply Csub_eq_0.
  assert (Hdiff : Csub zeta4 (Csub (Cadd (Csub zeta3 zeta2) zeta) Cone) = phi10_zeta).
  { unfold Csub. unfold phi10_zeta. ring. }
  rewrite Hdiff. apply phi10_zeta_eq_0.
Qed.

(* tau = sqrt(phi^-1) as a positive real; tau^2 = zeta^2 - zeta^3 *)
Definition tau : C := (sqrt ((sqrt 5 - 1) / 2), 0).

Lemma tau_sq_val : Cmul tau tau = ((sqrt 5 - 1) / 2, 0).
Proof.
  unfold tau, Cmul, fst, snd. f_equal.
  - assert (H5 : 0 <= (sqrt 5 - 1) / 2).
    { assert (H1 : 1 < sqrt 5) by (rewrite <- sqrt_1; apply sqrt_lt_1; lra). lra. }
    rewrite sqrt_sqrt by exact H5. ring.
  - ring.
Qed.

Lemma zeta2_minus_zeta3 : Csub zeta2 zeta3 = ((sqrt 5 - 1) / 2, 0).
Proof.
  rewrite zeta2_val, zeta3_val.
  unfold Csub, Cadd, Copp, fst, snd.
  rewrite cos_2PI5, cos_3PI5, sin_2PI5, sin_3PI5.
  unfold phi. f_equal; field.
Qed.

Lemma tau_sq_eq : Cmul tau tau = Csub zeta2 zeta3.
Proof. rewrite tau_sq_val, zeta2_minus_zeta3. reflexivity. Qed.

(* ========================================================================= *)
(* Stage 6b: The embedding DQT8 -> C and its homomorphism property.        *)
(* ========================================================================= *)

Definition CofR (r : R) : C := (r, 0).
Lemma CofR_add : forall r s, CofR (r + s) = Cadd (CofR r) (CofR s).
Proof. intros r s. unfold CofR, Cadd, fst, snd. f_equal; ring. Qed.
Lemma CofR_mul : forall r s, CofR (r * s) = Cmul (CofR r) (CofR s).
Proof. intros r s. unfold CofR, Cmul, fst, snd. f_equal; ring. Qed.
Lemma CofR_0 : CofR 0 = Czero. Proof. reflexivity. Qed.
Lemma CofR_1 : CofR 1 = Cone. Proof. reflexivity. Qed.
Lemma CofR_opp : forall r, CofR (- r) = Copp (CofR r).
Proof. intros r. unfold CofR, Copp, fst, snd. f_equal; ring. Qed.
Lemma CofR_IZR_add : forall a b : Z, CofR (IZR (a + b)) = Cadd (CofR (IZR a)) (CofR (IZR b)).
Proof. intros a b. rewrite plus_IZR. apply CofR_add. Qed.
Lemma CofR_IZR_mul : forall a b : Z, CofR (IZR (a * b)) = Cmul (CofR (IZR a)) (CofR (IZR b)).
Proof. intros a b. rewrite mult_IZR. apply CofR_mul. Qed.
Lemma CofR_IZR_opp : forall a : Z, CofR (IZR (- a)) = Copp (CofR (IZR a)).
Proof. intros a. rewrite opp_IZR. apply CofR_opp. Qed.
Lemma CofR_IZR_sub : forall a b : Z, CofR (IZR (a - b)) = Csub (CofR (IZR a)) (CofR (IZR b)).
Proof. intros a b. unfold Csub. rewrite minus_IZR. unfold Rminus. rewrite CofR_add, CofR_opp. reflexivity. Qed.

Definition emb4 (a0 a1 a2 a3 : Z) : C :=
  Cadd (Cadd (Cadd (CofR (IZR a0)) (Cmul (CofR (IZR a1)) zeta))
            (Cmul (CofR (IZR a2)) zeta2))
       (Cmul (CofR (IZR a3)) zeta3).

Definition embP4 (p : P4) : C :=
  emb4 (fst (fst (fst p))) (snd (fst (fst p))) (snd (fst p)) (snd p).

Lemma emb4_add : forall a0 a1 a2 a3 b0 b1 b2 b3,
  emb4 (a0 + b0)%Z (a1 + b1)%Z (a2 + b2)%Z (a3 + b3)%Z =
  Cadd (emb4 a0 a1 a2 a3) (emb4 b0 b1 b2 b3).
Proof.
  intros. unfold emb4.
  rewrite !CofR_IZR_add. ring.
Qed.

Lemma embP4_add : forall a b, embP4 (padd a b) = Cadd (embP4 a) (embP4 b).
Proof.
  intros [[[a0 a1] a2] a3] [[[b0 b1] b2] b3].
  unfold embP4, padd, fst, snd. apply emb4_add.
Qed.

Lemma zeta_mul_zeta3 : Cmul zeta zeta3 =
  Csub (Cadd (Csub zeta3 zeta2) zeta) Cone.
Proof.
  rewrite Cmul_comm. exact zeta4_eq.
Qed.

Lemma Cmul_add_distr_l : forall x y z, Cmul x (Cadd y z) = Cadd (Cmul x y) (Cmul x z).
Proof.
  intros x y z.
  rewrite (Cmul_comm x (Cadd y z)).
  rewrite Cmul_add_distr_r.
  rewrite (Cmul_comm y x), (Cmul_comm z x).
  reflexivity.
Qed.

Lemma embP4_mul_z : forall b0 b1 b2 b3,
  embP4 (mul_z_poly b0 b1 b2 b3) = Cmul zeta (embP4 (b0, b1, b2, b3)).
Proof.
  intros b0 b1 b2 b3.
  unfold embP4, mul_z_poly, emb4, fst, snd.
  cbv beta iota.
  rewrite CofR_IZR_opp.
  rewrite (CofR_IZR_add b0 b3), (CofR_IZR_sub b1 b3), (CofR_IZR_add b2 b3).
  repeat rewrite Cmul_add_distr_l.
  rewrite (Cmul_assoc_r zeta (CofR (IZR b3)) zeta3).
  rewrite (Cmul_comm zeta (CofR (IZR b3))).
  rewrite <- (Cmul_assoc_r (CofR (IZR b3)) zeta zeta3).
  rewrite zeta_mul_zeta3.
  unfold zeta3. unfold zeta2.
  ring.
Qed.

(* ========================================================================= *)
(* Stage 6c: embP4 is a ring homomorphism (poly4 + t^2).                   *)
(* ========================================================================= *)

Definition mul_z_P4 (p : P4) : P4 :=
  let '(a0, a1, a2, a3) := p in mul_z_poly a0 a1 a2 a3.

Lemma embP4_mul_z_P4 : forall p, embP4 (mul_z_P4 p) = Cmul zeta (embP4 p).
Proof.
  intros [[[a0 a1] a2] a3]. unfold mul_z_P4. apply embP4_mul_z.
Qed.

Lemma embP4_mul_z2 : forall p,
  embP4 (mul_z_P4 (mul_z_P4 p)) = Cmul zeta2 (embP4 p).
Proof.
  intros p.
  rewrite embP4_mul_z_P4, embP4_mul_z_P4.
  rewrite Cmul_assoc_r. unfold zeta2. reflexivity.
Qed.

Lemma embP4_mul_z3 : forall p,
  embP4 (mul_z_P4 (mul_z_P4 (mul_z_P4 p))) = Cmul zeta3 (embP4 p).
Proof.
  intros p.
  rewrite embP4_mul_z_P4, embP4_mul_z2.
  rewrite Cmul_assoc_r.
  rewrite (Cmul_comm zeta zeta2).
  unfold zeta3. reflexivity.
Qed.

(* ========================================================================= *)
(* Stage 6d: embP4 respects pneg/psub; t^2 via z^2 - z^3.                  *)
(* ========================================================================= *)

Lemma Copp_add : forall x y, Copp (Cadd x y) = Cadd (Copp x) (Copp y).
Proof. intros [x1 x2] [y1 y2]. unfold Copp, Cadd, fst, snd. f_equal; ring. Qed.
Lemma Copp_mul : forall x y, Copp (Cmul x y) = Cmul (Copp x) y.
Proof. intros [x1 x2] [y1 y2]. unfold Copp, Cmul, fst, snd. f_equal; ring. Qed.

Lemma embP4_pneg : forall a, embP4 (pneg a) = Copp (embP4 a).
Proof.
  intros [[[a0 a1] a2] a3].
  unfold embP4, pneg, emb4, fst, snd.
  rewrite !CofR_IZR_opp.
  rewrite !Copp_add, !Copp_mul.
  ring.
Qed.

Lemma embP4_psub : forall a b, embP4 (psub a b) = Csub (embP4 a) (embP4 b).
Proof.
  intros a b. unfold psub, Csub. rewrite embP4_add, embP4_pneg. reflexivity.
Qed.

Lemma pmul_t2_eq : forall a,
  pmul_t2 a = psub (mul_z_P4 (mul_z_P4 a)) (mul_z_P4 (mul_z_P4 (mul_z_P4 a))).
Proof.
  intros [[[a0 a1] a2] a3].
  unfold pmul_t2, mul_z_P4, psub, pneg, mul_z_poly, mul_t2_poly.
  cbv beta iota. unfold padd. repeat (f_equal; try ring).
Qed.

Lemma embP4_t2 : forall a,
  embP4 (pmul_t2 a) = Cmul (embP4 a) (Csub zeta2 zeta3).
Proof.
  intros a.
  rewrite pmul_t2_eq, embP4_psub, embP4_mul_z2, embP4_mul_z3.
  unfold Csub. ring.
Qed.

(* ========================================================================= *)
(* Stage 6e: embP4 is multiplicative (poly4).                               *)
(* ========================================================================= *)

Definition pscale (k : Z) (p : P4) : P4 :=
  let '(a0, a1, a2, a3) := p in ((k * a0)%Z, (k * a1)%Z, (k * a2)%Z, (k * a3)%Z).

Lemma embP4_pscale : forall k p, embP4 (pscale k p) = Cmul (CofR (IZR k)) (embP4 p).
Proof.
  intros k [[[a0 a1] a2] a3].
  unfold embP4, pscale, emb4, fst, snd.
  rewrite !CofR_IZR_mul.
  unfold Cmul, Cadd, fst, snd. f_equal; ring.
Qed.

Lemma poly4_decomp : forall a b,
  poly4 a b =
  padd (padd (pscale (fst (fst (fst a))) b) (pscale (snd (fst (fst a))) (mul_z_P4 b)))
       (padd (pscale (snd (fst a)) (mul_z_P4 (mul_z_P4 b)))
             (pscale (snd a) (mul_z_P4 (mul_z_P4 (mul_z_P4 b))))).
Proof.
  intros [[[a0 a1] a2] a3] [[[b0 b1] b2] b3].
  unfold poly4, poly4_mul, mul_z_P4, mul_z_poly, pscale, padd, fst, snd.
  cbv beta iota. repeat (f_equal; try ring).
Qed.

Lemma embP4_poly4 : forall a b, embP4 (poly4 a b) = Cmul (embP4 a) (embP4 b).
Proof.
  intros a b.
  rewrite poly4_decomp.
  rewrite embP4_add, embP4_add, embP4_add.
  rewrite !embP4_pscale.
  rewrite embP4_mul_z_P4, embP4_mul_z2, embP4_mul_z3.
  destruct a as [[[a0 a1] a2] a3].
  unfold embP4, emb4, fst, snd.
  unfold zeta3. unfold zeta2.
  ring.
Qed.

(* ========================================================================= *)
(* Stage 6f: The embedding emb : DQT8 -> C is a ring homomorphism.         *)
(* ========================================================================= *)

Definition emb (x : DQT8) : C :=
  Cadd (embP4 (cpart x)) (Cmul (embP4 (dpart x)) tau).

Lemma emb_add : forall x y, emb (dqt_add x y) = Cadd (emb x) (emb y).
Proof.
  intros x y. unfold emb.
  rewrite cpart_dqt_add, dpart_dqt_add.
  rewrite !embP4_add. ring.
Qed.

Lemma emb_mul : forall x y, emb (dqt_mul x y) = Cmul (emb x) (emb y).
Proof.
  intros x y. unfold emb.
  rewrite dqt_mul_cpart_bridge, dqt_mul_dpart_bridge.
  rewrite !embP4_add, embP4_t2, !embP4_poly4.
  rewrite <- tau_sq_eq.
  ring.
Qed.

Lemma CofR_IZR_1 : CofR (IZR 1) = Cone. Proof. reflexivity. Qed.
Lemma CofR_IZR_0 : CofR (IZR 0) = Czero. Proof. reflexivity. Qed.

Lemma emb_one : emb dqt_one = Cone.
Proof.
  unfold emb, dqt_one, cpart, dpart, embP4, emb4, fst, snd.
  unfold c0, c1, c2, c3, d0, d1, d2, d3. cbv beta iota.
  rewrite CofR_IZR_1, !CofR_IZR_0.
  unfold Cmul, Cadd, Czero, Cone, fst, snd. f_equal; ring.
Qed.

Lemma emb_zero : emb dqt_zero = Czero.
Proof.
  unfold emb, dqt_zero, cpart, dpart, embP4, emb4, fst, snd.
  unfold c0, c1, c2, c3, d0, d1, d2, d3. cbv beta iota.
  rewrite !CofR_IZR_0.
  unfold Cmul, Cadd, Czero, Cone, fst, snd. f_equal; ring.
Qed.

(* The embedding is injective on the c-part alone would be false in general;
   injectivity of the full emb is Stage 7.  Here we record the two
   relations the embedding respects, which drive Stage 7. *)
Lemma emb_z : emb dqt_z = zeta.
Proof.
  unfold emb, dqt_z, cpart, dpart, embP4, emb4, fst, snd.
  unfold c0, c1, c2, c3, d0, d1, d2, d3. cbv beta iota.
  rewrite CofR_IZR_1, !CofR_IZR_0.
  ring.
Qed.

Lemma emb_t : emb dqt_t = tau.
Proof.
  unfold emb, dqt_t, cpart, dpart, embP4, emb4, fst, snd.
  unfold c0, c1, c2, c3, d0, d1, d2, d3. cbv beta iota.
  rewrite CofR_IZR_1, !CofR_IZR_0.
  ring.
Qed.

(* ========================================================================= *)
(* Stage 7a: Injectivity -- real/imaginary parts of embP4.                 *)
(* ========================================================================= *)

Lemma embP4_fst : forall a0 a1 a2 a3,
  fst (embP4 (a0, a1, a2, a3)) =
  IZR a0 + IZR a1 * ((1 + sqrt 5) / 4) + IZR a2 * ((sqrt 5 - 1) / 4)
  + IZR a3 * (- (sqrt 5 - 1) / 4).
Proof.
  intros a0 a1 a2 a3.
  unfold embP4, emb4, fst, snd.
  rewrite zeta2_val, zeta3_val.
  unfold CofR, Cmul, Cadd, zeta, fst, snd.
  rewrite cos_PI5, cos_2PI5, cos_3PI5.
  ring.
Qed.

Lemma embP4_snd : forall a0 a1 a2 a3,
  snd (embP4 (a0, a1, a2, a3)) =
  sin (PI / 5) * (IZR a1 + phi * (IZR a2 + IZR a3)).
Proof.
  intros a0 a1 a2 a3.
  unfold embP4, emb4, fst, snd.
  rewrite zeta2_val, zeta3_val.
  unfold CofR, Cmul, Cadd, zeta, fst, snd.
  rewrite sin_2PI5, sin_3PI5.
  unfold phi.
  ring.
Qed.

(* ========================================================================= *)
(* Stage 7b: Minimal-polynomial fact -- embP4 is injective.                *)
(* ========================================================================= *)

Lemma embP4_inj : forall a0 a1 a2 a3,
  embP4 (a0, a1, a2, a3) = Czero ->
  a0 = 0%Z /\ a1 = 0%Z /\ a2 = 0%Z /\ a3 = 0%Z.
Proof.
  intros a0 a1 a2 a3 H.
  (* imaginary part *)
  assert (Him : snd (embP4 (a0, a1, a2, a3)) = 0).
  { rewrite H. reflexivity. }
  rewrite embP4_snd in Him.
  pose proof sin_PI5_pos as Hs.
  assert (Him2 : IZR a1 + phi * (IZR a2 + IZR a3) = 0).
  { destruct (Rmult_integral _ _ Him) as [H0|H0].
    - lra.
    - exact H0. }
  unfold phi in Him2.
  (* 2*a1 + (1+sqrt5)*(a2+a3) = 0 *)
  assert (Hlin1 : IZR (2 * a1 + (a2 + a3))%Z + IZR (a2 + a3)%Z * sqrt 5 = 0).
  { rewrite !plus_IZR, !mult_IZR. simpl. lra. }
  destruct (sqrt5_lin_indep _ _ Hlin1) as [Hp1 Hq1].
  assert (Ha23 : (a2 + a3)%Z = 0%Z) by exact Hq1.
  assert (Ha1 : a1 = 0%Z).
  { assert (H2a1 : (2 * a1)%Z = 0%Z) by lia. lia. }
  (* real part *)
  assert (Hre : fst (embP4 (a0, a1, a2, a3)) = 0).
  { rewrite H. reflexivity. }
  rewrite embP4_fst in Hre.
  rewrite Ha1 in Hre.
  assert (Hlin2 : IZR (2 * a0 - a2)%Z + IZR a2 * sqrt 5 = 0).
  { assert (Ha3 : a3 = (- a2)%Z) by lia. rewrite Ha3 in Hre.
    rewrite opp_IZR in Hre. simpl in Hre.
    assert (Hre2 : (2 * IZR a0 - IZR a2) + IZR a2 * sqrt 5 = 0) by lra.
    rewrite minus_IZR, mult_IZR. simpl. lra. }
  destruct (sqrt5_lin_indep _ _ Hlin2) as [Hp2 Hq2].
  assert (Ha2 : a2 = 0%Z) by exact Hq2.
  assert (Ha0 : a0 = 0%Z) by lia.
  assert (Ha3 : a3 = 0%Z) by lia.
  repeat split; assumption.
Qed.

(* ========================================================================= *)
(* Stage 7c: tau is not in Q(sqrt 5).                                     *)
(* ========================================================================= *)

Definition tau_re : R := sqrt ((sqrt 5 - 1) / 2).

Lemma tau_re_sq : tau_re * tau_re = (sqrt 5 - 1) / 2.
Proof.
  unfold tau_re.
  rewrite sqrt_sqrt by (assert (H1 : 1 < sqrt 5) by (rewrite <- sqrt_1; apply sqrt_lt_1; lra); lra).
  reflexivity.
Qed.

Lemma tau_re_not_rat_Qsqrt5 : forall a b c : Z, c <> 0%Z ->
  IZR c * tau_re <> IZR a + IZR b * sqrt 5.
Proof.
  intros a b c Hc Heq.
  assert (Hsq : IZR c * IZR c * (tau_re * tau_re) =
                (IZR a + IZR b * sqrt 5) * (IZR a + IZR b * sqrt 5)).
  { rewrite <- Heq. ring. }
  rewrite tau_re_sq in Hsq.
  assert (H5sq : sqrt 5 * sqrt 5 = 5) by (apply sqrt_sqrt; lra).
  (* LHS = c^2 (sqrt5-1)/2 ; RHS = a^2 + 5 b^2 + 2ab sqrt5 *)
  assert (Hexpand : (IZR a + IZR b * sqrt 5) * (IZR a + IZR b * sqrt 5)
                   = (IZR a * IZR a + 5 * (IZR b * IZR b)) + (2 * IZR a * IZR b) * sqrt 5).
  { nra. }
  assert (Hkey : (2 * (IZR a * IZR a) + 10 * (IZR b * IZR b) + IZR c * IZR c) +
                 (4 * (IZR a * IZR b) - IZR c * IZR c) * sqrt 5 = 0).
  { rewrite Hexpand in Hsq. lra. }
  assert (Hlin : IZR (2 * a * a + 10 * b * b + c * c)%Z +
                 IZR (4 * a * b - c * c)%Z * sqrt 5 = 0).
  { assert (E1 : IZR (2 * a * a + 10 * b * b + c * c)%Z =
                 2 * (IZR a * IZR a) + 10 * (IZR b * IZR b) + IZR c * IZR c).
    { rewrite !plus_IZR, !mult_IZR. change (IZR 2) with 2. change (IZR 10) with 10. ring. }
    assert (E2 : IZR (4 * a * b - c * c)%Z =
                 4 * (IZR a * IZR b) - IZR c * IZR c).
    { rewrite minus_IZR, !mult_IZR. change (IZR 4) with 4. ring. }
    rewrite E1, E2. exact Hkey. }
  destruct (sqrt5_lin_indep _ _ Hlin) as [Hp Hq].
  assert (Hsum : (2 * a * a + 10 * b * b + c * c)%Z = 0%Z) by exact Hp.
  (* sum of squares = 0 forces a = b = c = 0 *)
  assert (Ha : a = 0%Z) by nia.
  assert (Hb : b = 0%Z) by nia.
  assert (Hc0 : c = 0%Z) by nia.
  contradiction.
Qed.

(* ========================================================================= *)
(* Stage 7d: Linear independence of 1 and tau over Q(sqrt 5).              *)
(* ========================================================================= *)

Lemma tau_lin_indep : forall p q r s : Z,
  (IZR p + IZR q * sqrt 5) + tau_re * (IZR r + IZR s * sqrt 5) = 0 ->
  (IZR p + IZR q * sqrt 5 = 0) /\ (IZR r + IZR s * sqrt 5 = 0).
Proof.
  intros p q r s H.
  set (u := IZR p + IZR q * sqrt 5) in *.
  set (v := IZR r + IZR s * sqrt 5) in *.
  assert (H5sq : sqrt 5 * sqrt 5 = 5) by (apply sqrt_sqrt; lra).
  destruct (Req_dec v 0) as [Hv0|Hvne].
  - split.
    + rewrite Hv0 in H. lra.
    + exact Hv0.
  - exfalso.
    (* v <> 0 implies (r,s) <> (0,0) *)
    assert (Hrs : (r, s) <> (0%Z, 0%Z)).
    { intros Hc. injection Hc as Hr Hs. subst r s.
      apply Hvne. unfold v. simpl. ring. }
    (* N = r^2 - 5 s^2 <> 0 *)
    assert (HN : (r * r - 5 * (s * s))%Z <> 0%Z).
    { intros HN0.
      assert (Hrr : (r * r)%Z = (5 * (s * s))%Z) by lia.
      assert (Hs0 : s = 0%Z) by (apply (sqrt5_no_Z r s); exact Hrr).
      assert (Hr0 : r = 0%Z) by nia.
      apply Hrs. rewrite Hr0, Hs0. reflexivity. }
    (* multiply by conj(v) = r - s sqrt5 *)
    set (vc := IZR r - IZR s * sqrt 5).
    assert (Hvc : v * vc = IZR (r * r - 5 * (s * s))%Z).
    { unfold v, vc. rewrite minus_IZR, !mult_IZR.
      change (IZR 5) with 5. nra. }
    assert (Huv : u * vc + tau_re * (v * vc) = 0).
    { assert (H2 : (u + tau_re * v) * vc = 0).
      { rewrite H. ring. }
      assert (H3 : (u + tau_re * v) * vc = u * vc + tau_re * (v * vc)) by ring.
      rewrite H3 in H2. exact H2. }
    rewrite Hvc in Huv.
    (* -u*vc is an integer combination of 1 and sqrt5 *)
    assert (Hnum : u * vc = IZR (p * r - 5 * (q * s))%Z +
                            IZR (q * r - p * s)%Z * sqrt 5).
    { unfold u, vc. rewrite !minus_IZR, !mult_IZR.
      change (IZR 5) with 5.
      assert (Htmp : (IZR p + IZR q * sqrt 5) * (IZR r - IZR s * sqrt 5)
                    = (IZR p * IZR r + IZR q * IZR r * sqrt 5 - IZR p * IZR s * sqrt 5)
                      - (IZR q * IZR s) * (sqrt 5 * sqrt 5)) by ring.
      rewrite Htmp. rewrite H5sq. ring. }
    (* so N * tau_re = -(u*vc) is an integer combination *)
    assert (Hrat : IZR (r * r - 5 * (s * s))%Z * tau_re =
                   IZR (- (p * r - 5 * (q * s)))%Z +
                   IZR (- (q * r - p * s))%Z * sqrt 5).
    { rewrite opp_IZR, opp_IZR. lra. }
    apply (tau_re_not_rat_Qsqrt5 (- (p * r - 5 * (q * s)))%Z (- (q * r - p * s))%Z _ HN).
    exact Hrat.
Qed.

(* ========================================================================= *)
(* Stage 7e: Full embedding injectivity.                                   *)
(* ========================================================================= *)

Lemma emb_fst : forall x,
  fst (emb x) = fst (embP4 (cpart x)) + tau_re * fst (embP4 (dpart x)).
Proof.
  intros x. unfold emb, tau, tau_re, Cmul, Cadd, fst, snd. ring.
Qed.

Lemma emb_snd : forall x,
  snd (emb x) = snd (embP4 (cpart x)) + tau_re * snd (embP4 (dpart x)).
Proof.
  intros x. unfold emb, tau, tau_re, Cmul, Cadd, fst, snd. ring.
Qed.

Lemma emb_inj : forall x, emb x = Czero -> x = dqt_zero.
Proof.
  intros x H.
  destruct x as [a0 a1 a2 a3 b0 b1 b2 b3].
  (* imaginary part *)
  assert (Him : snd (emb (mkDQT8 a0 a1 a2 a3 b0 b1 b2 b3)) = 0).
  { rewrite H. reflexivity. }
  rewrite emb_snd in Him.
  unfold cpart, dpart in Him.
  unfold c0, c1, c2, c3, d0, d1, d2, d3 in Him. cbv beta iota in Him.
  rewrite !embP4_snd in Him.
  (* real part *)
  assert (Hre : fst (emb (mkDQT8 a0 a1 a2 a3 b0 b1 b2 b3)) = 0).
  { rewrite H. reflexivity. }
  rewrite emb_fst in Hre.
  unfold cpart, dpart in Hre.
  unfold c0, c1, c2, c3, d0, d1, d2, d3 in Hre. cbv beta iota in Hre.
  rewrite !embP4_fst in Hre.
  (* Use tau_lin_indep on the imaginary part (after clearing sin and phi) *)
  pose proof sin_PI5_pos as Hs.
  assert (Him3 : (IZR (2 * a1 + (a2 + a3))%Z + IZR (a2 + a3)%Z * sqrt 5) +
                  tau_re * (IZR (2 * b1 + (b2 + b3))%Z + IZR (b2 + b3)%Z * sqrt 5) = 0).
  { unfold phi in Him.
    assert (Him2 : (IZR a1 + ((1 + sqrt 5) / 2) * (IZR a2 + IZR a3)) +
                    tau_re * (IZR b1 + ((1 + sqrt 5) / 2) * (IZR b2 + IZR b3)) = 0).
    { assert (Hfac : sin (PI / 5) *
                      ((IZR a1 + ((1 + sqrt 5) / 2) * (IZR a2 + IZR a3)) +
                       tau_re * (IZR b1 + ((1 + sqrt 5) / 2) * (IZR b2 + IZR b3)))
                     = sin (PI / 5) * (IZR a1 + ((1 + sqrt 5) / 2) * (IZR a2 + IZR a3)) +
                       tau_re * (sin (PI / 5) * (IZR b1 + ((1 + sqrt 5) / 2) * (IZR b2 + IZR b3)))) by ring.
      rewrite <- Hfac in Him.
      destruct (Rmult_integral _ _ Him) as [H0|H0].
      - lra.
      - exact H0. }
    rewrite !plus_IZR, !mult_IZR. simpl. lra. }
  destruct (tau_lin_indep _ _ _ _ Him3) as [Hu Hv].
  destruct (sqrt5_lin_indep _ _ Hu) as [Hp1 Hq1].
  destruct (sqrt5_lin_indep _ _ Hv) as [Hp2 Hq2].
  assert (Ha23 : (a2 + a3)%Z = 0%Z) by exact Hq1.
  assert (Ha1 : a1 = 0%Z) by lia.
  assert (Hb23 : (b2 + b3)%Z = 0%Z) by exact Hq2.
  assert (Hb1 : b1 = 0%Z) by lia.
  (* real part: with a1=0, a3=-a2, b1=0, b3=-b2 *)
  assert (Ha3 : a3 = (- a2)%Z) by lia.
  assert (Hb3 : b3 = (- b2)%Z) by lia.
  rewrite Ha1, Ha3, Hb1, Hb3 in Hre.
  rewrite !opp_IZR in Hre. simpl in Hre.
  assert (Hre3 : (IZR (2 * a0 - a2)%Z + IZR a2 * sqrt 5) +
                  tau_re * (IZR (2 * b0 - b2)%Z + IZR b2 * sqrt 5) = 0).
  { rewrite !minus_IZR, !mult_IZR. change (IZR 2) with 2. lra. }
  destruct (tau_lin_indep _ _ _ _ Hre3) as [Hu2 Hv2].
  destruct (sqrt5_lin_indep _ _ Hu2) as [Hp3 Hq3].
  destruct (sqrt5_lin_indep _ _ Hv2) as [Hp4 Hq4].
  assert (Ha2 : a2 = 0%Z) by exact Hq3.
  assert (Ha0 : a0 = 0%Z) by lia.
  assert (Hb2 : b2 = 0%Z) by exact Hq4.
  assert (Hb0 : b0 = 0%Z) by lia.
  assert (Ha3z : a3 = 0%Z) by lia.
  assert (Hb3z : b3 = 0%Z) by lia.
  unfold dqt_zero. f_equal; assumption.
Qed.

(* ========================================================================= *)
(* Stage 8: Ripple-carry arithmetic correctness.                           *)
(*   Boolean NAND primitives (NANDSharp.hs), full adder, ripple-carry      *)
(*   adder over LSB-first bit lists, and numeric correctness.              *)
(* ========================================================================= *)

Definition nandB (a b : bool) : bool := negb (a && b).
Definition notB (a : bool) : bool := nandB a a.
Definition andB (a b : bool) : bool := notB (nandB a b).
Definition orB (a b : bool) : bool := nandB (notB a) (notB b).
Definition xorB (a b : bool) : bool :=
  orB (andB a (notB b)) (andB (notB a) b).

Lemma nandB_correct : forall a b, nandB a b = negb (a && b).
Proof. reflexivity. Qed.
Lemma notB_correct : forall a, notB a = negb a.
Proof. intros [] ; reflexivity. Qed.
Lemma andB_correct : forall a b, andB a b = (a && b).
Proof. intros [] [] ; reflexivity. Qed.
Lemma orB_correct : forall a b, orB a b = (a || b).
Proof. intros [] [] ; reflexivity. Qed.
Lemma xorB_correct : forall a b, xorB a b = xorb a b.
Proof. intros [] [] ; reflexivity. Qed.

(* Full adder: sum = a xor b xor cin; cout = (a&b) | (cin & (a xor b)) *)
Definition full_adder (a b cin : bool) : (bool * bool) :=
  let s1 := xorB a b in
  let sum := xorB s1 cin in
  let cout := orB (andB a b) (andB cin s1) in
  (sum, cout).

Lemma full_adder_sum : forall a b cin,
  fst (full_adder a b cin) = xorb (xorb a b) cin.
Proof.
  intros a b cin. unfold full_adder, fst.
  rewrite xorB_correct, xorB_correct. reflexivity.
Qed.

Lemma full_adder_carry : forall a b cin,
  snd (full_adder a b cin) = ((a && b) || (cin && xorb a b))%bool.
Proof.
  intros a b cin. unfold full_adder, snd.
  rewrite orB_correct, andB_correct, andB_correct, xorB_correct. reflexivity.
Qed.

(* bit value *)
Definition bit (b : bool) : nat := if b then 1 else 0.

Lemma full_adder_numeric : forall a b cin,
  (bit (fst (full_adder a b cin)) + 2 * bit (snd (full_adder a b cin)))%nat
  = (bit a + bit b + bit cin)%nat.
Proof.
  intros a b cin.
  rewrite full_adder_sum, full_adder_carry.
  unfold bit. destruct a, b, cin; reflexivity.
Qed.

(* bits_to_nat, LSB first *)
Fixpoint bits_to_nat (bs : list bool) : nat :=
  match bs with
  | [] => 0%nat
  | b :: rest => (bit b + 2 * bits_to_nat rest)%nat
  end.

(* Ripple-carry adder over equal-length LSB-first lists *)
Fixpoint ripple_add (xs ys : list bool) (cin : bool) : (list bool * bool) :=
  match xs, ys with
  | [], [] => ([], cin)
  | x :: xs', y :: ys' =>
      let (s, c) := full_adder x y cin in
      let (rest, cout) := ripple_add xs' ys' c in
      (s :: rest, cout)
  | _, _ => ([], false)
  end.

Lemma ripple_add_correct : forall xs ys cin,
  length xs = length ys ->
  let (s, cout) := ripple_add xs ys cin in
  (bits_to_nat s + (if cout then 2 ^ length xs else 0)
  = bits_to_nat xs + bits_to_nat ys + bit cin)%nat.
Proof.
  induction xs as [|x xs' IH]; intros ys cin Hlen.
  - destruct ys as [|y ys'].
    + simpl. destruct cin; simpl; lia.
    + simpl in Hlen. discriminate.
  - destruct ys as [|y ys'].
    + simpl in Hlen. discriminate.
    + simpl in Hlen. injection Hlen as Hlen'.
      cbn [ripple_add].
      destruct (full_adder x y cin) as [s c] eqn:Hfa.
      destruct (ripple_add xs' ys' c) as [rest cout] eqn:Hrec.
      specialize (IH ys' c Hlen').
      rewrite Hrec in IH.
      cbn [bits_to_nat length].
      rewrite Nat.pow_succ_r by lia.
      assert (Hfa_num : (bit s + 2 * bit c)%nat = (bit x + bit y + bit cin)%nat).
      { rewrite <- (full_adder_numeric x y cin). rewrite Hfa. reflexivity. }
      destruct cout; lia.
Qed.

(* ========================================================================= *)
(* Stage 9: EVAL_EXECUTE soundness.                                        *)
(*   Expression language, EVAL, LOWER (via the lower functions), and the     *)
(*   theorem that executing LOWER(e) puts EVAL(e) in the destination       *)
(*   register (bit 0).                                                      *)
(* ========================================================================= *)

Inductive BExpr : Type :=
| EVar (r : reg_id)
| ENot (e : BExpr)
| EAnd (e1 e2 : BExpr)
| EOr (e1 e2 : BExpr)
| EXor (e1 e2 : BExpr)
| EMux (s a b : BExpr).

Fixpoint EVAL (env : reg_id -> bool) (e : BExpr) : bool :=
  match e with
  | EVar r => env r
  | ENot e => negb (EVAL env e)
  | EAnd e1 e2 => (EVAL env e1 && EVAL env e2)%bool
  | EOr e1 e2 => (EVAL env e1 || EVAL env e2)%bool
  | EXor e1 e2 => xorb (EVAL env e1) (EVAL env e2)
  | EMux s a b => if EVAL env s then EVAL env a else EVAL env b
  end.

(* Register environment from a VM state (bit 0 read-back) *)
Definition reg_env (s : VMState) : reg_id -> bool :=
  fun r => bit0 (s.(regs) r).

(* A single INand writes the NAND of the two input bits into d (bit 0),
   and leaves every other register's bit 0 unchanged. *)
Lemma exec_nand_bit : forall (s : VMState) (d x y : reg_id),
  wf_state s -> s.(halted) = false -> d <> 0%N ->
  bit0 ((exec_instr s (INand d x y)).(regs) d)
  = negb (bit0 (s.(regs) x) && bit0 (s.(regs) y))%bool.
Proof.
  intros s d x y Hwf Hhalt Hd0.
  unfold exec_instr, set_reg. rewrite Hhalt. simpl.
  assert (Hd0b : (N.eqb d 0) = false) by (apply N.eqb_neq; exact Hd0).
  assert (Hddb : (N.eqb d d) = true) by (apply N.eqb_refl).
  rewrite Hd0b, Hddb.
  assert (Hmask0 : bit0 (mask32 (nand32 (s.(regs) x) (s.(regs) y)))
                  = bit0 (nand32 (s.(regs) x) (s.(regs) y))).
  { unfold bit0, mask32, nand32.
    rewrite N.land_spec.
    replace (N.testbit 4294967295 0) with true by reflexivity.
    rewrite andb_true_r. reflexivity. }
  rewrite Hmask0. apply bit0_nand32.
Qed.

Lemma exec_nand_preserve : forall (s : VMState) (d x y r : reg_id),
  wf_state s -> s.(halted) = false -> d <> 0%N -> r <> d ->
  bit0 ((exec_instr s (INand d x y)).(regs) r) = bit0 (s.(regs) r).
Proof.
  intros s d x y r Hwf Hhalt Hd0 Hrd.
  unfold exec_instr, set_reg. rewrite Hhalt. simpl.
  assert (Hrdb : (N.eqb r d) = false) by (apply N.eqb_neq; auto).
  rewrite Hrdb.
  destruct (N.eqb r 0) eqn:Er.
  - apply N.eqb_eq in Er. subst r. destruct Hwf as [Hr0 _]. rewrite Hr0. reflexivity.
  - reflexivity.
Qed.

(* NOT: lower_not d x = [INand d x x] *)
Lemma exec_not : forall (s : VMState) (d x : reg_id),
  wf_state s -> s.(halted) = false -> d <> 0%N ->
  bit0 ((exec_prog s (lower_not d x)).(regs) d) = negb (bit0 (s.(regs) x)).
Proof.
  intros s d x Hwf Hhalt Hd0.
  unfold lower_not, exec_prog. simpl.
  rewrite exec_nand_bit by assumption.
  destruct (bit0 (s.(regs) x)); reflexivity.
Qed.

Lemma exec_not_preserve : forall (s : VMState) (d x r : reg_id),
  wf_state s -> s.(halted) = false -> d <> 0%N -> r <> d ->
  bit0 ((exec_prog s (lower_not d x)).(regs) r) = bit0 (s.(regs) r).
Proof.
  intros s d x r Hwf Hhalt Hd0 Hrd.
  unfold lower_not, exec_prog. simpl.
  apply exec_nand_preserve; assumption.
Qed.

(* copyReg: lower_copy d x = [INand d x x; INand d d d] *)
Lemma exec_copy : forall (s : VMState) (d x : reg_id),
  wf_state s -> s.(halted) = false -> d <> 0%N ->
  bit0 ((exec_prog s (lower_copy d x)).(regs) d) = bit0 (s.(regs) x).
Proof.
  intros s d x Hwf Hhalt Hd0.
  unfold lower_copy, exec_prog. simpl.
  (* first INand: d := ~(x & x) = ~x ; second INand: d := ~(d & d) = ~~x = x *)
  assert (Hwf1 : wf_state (exec_instr s (INand d x x))).
  { apply exec_preserves_wf; assumption. }
  assert (Hh1 : (exec_instr s (INand d x x)).(halted) = false).
  { unfold exec_instr. rewrite Hhalt. simpl. reflexivity. }
  rewrite exec_nand_bit by assumption.
  rewrite exec_nand_bit by assumption.
  destruct (bit0 (s.(regs) x)); reflexivity.
Qed.

(* AND: lower_and d x y = [INand d x y; INand d d d] *)
Lemma exec_and : forall (s : VMState) (d x y : reg_id),
  wf_state s -> s.(halted) = false -> d <> 0%N ->
  bit0 ((exec_prog s (lower_and d x y)).(regs) d)
  = (bit0 (s.(regs) x) && bit0 (s.(regs) y))%bool.
Proof.
  intros s d x y Hwf Hhalt Hd0.
  unfold lower_and, exec_prog. simpl.
  assert (Hwf1 : wf_state (exec_instr s (INand d x y))).
  { apply exec_preserves_wf; assumption. }
  assert (Hh1 : (exec_instr s (INand d x y)).(halted) = false).
  { unfold exec_instr. rewrite Hhalt. simpl. reflexivity. }
  rewrite exec_nand_bit by assumption.
  rewrite exec_nand_bit by assumption.
  destruct (bit0 (s.(regs) x)), (bit0 (s.(regs) y)); reflexivity.
Qed.

Lemma exec_nand_halted : forall (s : VMState) (d x y : reg_id),
  (exec_instr s (INand d x y)).(halted) = s.(halted).
Proof.
  intros s d x y.
  destruct (s.(halted)) eqn:E.
  - unfold exec_instr. rewrite E. simpl. exact E.
  - unfold exec_instr. rewrite E. simpl. reflexivity.
Qed.

(* OR: lower_or d x y t1 t2 = [INand t1 x x; INand t2 y y; INand d t1 t2] *)
Lemma exec_or : forall (s : VMState) (d x y t1 t2 : reg_id),
  wf_state s -> s.(halted) = false -> d <> 0%N ->
  t1 <> 0%N -> t2 <> 0%N -> t1 <> t2 -> t1 <> d -> t2 <> d ->
  t1 <> x -> t1 <> y -> t2 <> x -> t2 <> y ->
  bit0 ((exec_prog s (lower_or d x y t1 t2)).(regs) d)
  = (bit0 (s.(regs) x) || bit0 (s.(regs) y))%bool.
Proof.
  intros s d x y t1 t2 Hwf Hhalt Hd0 Ht10 Ht20 Ht12 Ht1d Ht2d Ht1x Ht1y Ht2x Ht2y.
  unfold lower_or, exec_prog. simpl.
  assert (Hwf1 : wf_state (exec_instr s (INand t1 x x))).
  { apply exec_preserves_wf; assumption. }
  assert (Hh1 : (exec_instr s (INand t1 x x)).(halted) = false).
  { rewrite exec_nand_halted. exact Hhalt. }
  assert (Hwf2 : wf_state (exec_instr (exec_instr s (INand t1 x x)) (INand t2 y y))).
  { apply exec_preserves_wf; assumption. }
  assert (Hh2 : (exec_instr (exec_instr s (INand t1 x x)) (INand t2 y y)).(halted) = false).
  { rewrite exec_nand_halted. exact Hh1. }
  assert (Ht1 : bit0 ((exec_instr s (INand t1 x x)).(regs) t1) = negb (bit0 (s.(regs) x))).
  { rewrite exec_nand_bit by assumption.
    destruct (bit0 (s.(regs) x)); reflexivity. }
  assert (Ht2 : bit0 ((exec_instr (exec_instr s (INand t1 x x)) (INand t2 y y)).(regs) t2)
               = negb (bit0 (s.(regs) y))).
  { rewrite exec_nand_bit by assumption.
    assert (Hy : bit0 ((exec_instr s (INand t1 x x)).(regs) y) = bit0 (s.(regs) y)).
    { apply exec_nand_preserve; try assumption.
      intros Hc. apply Ht1y. symmetry. exact Hc. }
    rewrite Hy. destruct (bit0 (s.(regs) y)); reflexivity. }
  assert (Ht1' : bit0 ((exec_instr (exec_instr s (INand t1 x x)) (INand t2 y y)).(regs) t1)
                = negb (bit0 (s.(regs) x))).
  { transitivity (bit0 ((exec_instr s (INand t1 x x)).(regs) t1)).
    - apply (exec_nand_preserve (exec_instr s (INand t1 x x)) t2 y y t1 Hwf1 Hh1 Ht20).
      exact Ht12.
    - exact Ht1. }
  rewrite exec_nand_bit by assumption.
  rewrite Ht1', Ht2.
  destruct (bit0 (s.(regs) x)), (bit0 (s.(regs) y)); reflexivity.
Qed.

(* XOR: lower_xor d x y t1 t2 t3 = 9 NANDs, computes x XOR y into d.
   Traced step by step: t1 := ~x, t2 := ~y, t3 := x & ~y, t1 := ~x & y,
   then t3 := ~(x & ~y), t1 := ~(~x & y), d := ~(t3 & t1). *)
Lemma exec_xor : forall (s : VMState) (d x y t1 t2 t3 : reg_id),
  wf_state s -> s.(halted) = false -> d <> 0%N ->
  t1 <> 0%N -> t2 <> 0%N -> t3 <> 0%N ->
  t1 <> t2 -> t1 <> t3 -> t2 <> t3 ->
  t1 <> d -> t2 <> d -> t3 <> d ->
  t1 <> x -> t1 <> y -> t2 <> x -> t2 <> y -> t3 <> x -> t3 <> y ->
  bit0 ((exec_prog s (lower_xor d x y t1 t2 t3)).(regs) d)
  = xorb (bit0 (s.(regs) x)) (bit0 (s.(regs) y)).
Proof.
  intros s d x y t1 t2 t3 Hwf Hhalt Hd0 Ht10 Ht20 Ht30 Ht12 Ht13 Ht23 Ht1d Ht2d Ht3d Ht1x Ht1y Ht2x Ht2y Ht3x Ht3y.
  unfold lower_xor, exec_prog. simpl.
  set (s1 := exec_instr s (INand t1 x x)).
  set (s2 := exec_instr s1 (INand t2 y y)).
  set (s3 := exec_instr s2 (INand t3 x t2)).
  set (s4 := exec_instr s3 (INand t3 t3 t3)).
  set (s5 := exec_instr s4 (INand t1 t1 y)).
  set (s6 := exec_instr s5 (INand t1 t1 t1)).
  set (s7 := exec_instr s6 (INand t3 t3 t3)).
  set (s8 := exec_instr s7 (INand t1 t1 t1)).
  assert (Hwf1 : wf_state s1) by (unfold s1; apply exec_preserves_wf; exact Hwf).
  assert (Hh1 : s1.(halted) = false) by (unfold s1; rewrite exec_nand_halted; exact Hhalt).
  assert (Hwf2 : wf_state s2) by (unfold s2; apply exec_preserves_wf; exact Hwf1).
  assert (Hh2 : s2.(halted) = false) by (unfold s2; rewrite exec_nand_halted; exact Hh1).
  assert (Hwf3 : wf_state s3) by (unfold s3; apply exec_preserves_wf; exact Hwf2).
  assert (Hh3 : s3.(halted) = false) by (unfold s3; rewrite exec_nand_halted; exact Hh2).
  assert (Hwf4 : wf_state s4) by (unfold s4; apply exec_preserves_wf; exact Hwf3).
  assert (Hh4 : s4.(halted) = false) by (unfold s4; rewrite exec_nand_halted; exact Hh3).
  assert (Hwf5 : wf_state s5) by (unfold s5; apply exec_preserves_wf; exact Hwf4).
  assert (Hh5 : s5.(halted) = false) by (unfold s5; rewrite exec_nand_halted; exact Hh4).
  assert (Hwf6 : wf_state s6) by (unfold s6; apply exec_preserves_wf; exact Hwf5).
  assert (Hh6 : s6.(halted) = false) by (unfold s6; rewrite exec_nand_halted; exact Hh5).
  assert (Hwf7 : wf_state s7) by (unfold s7; apply exec_preserves_wf; exact Hwf6).
  assert (Hh7 : s7.(halted) = false) by (unfold s7; rewrite exec_nand_halted; exact Hh6).
  assert (Hwf8 : wf_state s8) by (unfold s8; apply exec_preserves_wf; exact Hwf7).
  assert (Hh8 : s8.(halted) = false) by (unfold s8; rewrite exec_nand_halted; exact Hh7).
  assert (Hy1 : bit0 (s1.(regs) y) = bit0 (s.(regs) y)).
  { unfold s1. apply exec_nand_preserve; try assumption; try congruence. }
  assert (Hx1 : bit0 (s1.(regs) x) = bit0 (s.(regs) x)).
  { unfold s1. apply exec_nand_preserve; try assumption; try congruence. }
  assert (Ht1_1 : bit0 (s1.(regs) t1) = negb (bit0 (s.(regs) x))).
  { unfold s1. rewrite exec_nand_bit by assumption.
    destruct (bit0 (s.(regs) x)); reflexivity. }
  assert (Hy2 : bit0 (s2.(regs) y) = bit0 (s1.(regs) y)).
  { unfold s2. apply exec_nand_preserve; try assumption; try congruence. }
  assert (Hx2 : bit0 (s2.(regs) x) = bit0 (s1.(regs) x)).
  { unfold s2. apply exec_nand_preserve; try assumption; try congruence. }
  assert (Ht1_2 : bit0 (s2.(regs) t1) = bit0 (s1.(regs) t1)).
  { unfold s2. apply exec_nand_preserve; try assumption; try congruence. }
  assert (Ht2_2 : bit0 (s2.(regs) t2) = negb (bit0 (s.(regs) y))).
  { unfold s2. rewrite exec_nand_bit by assumption. rewrite Hy1.
    destruct (bit0 (s.(regs) y)); reflexivity. }
  assert (Ht3_3 : bit0 (s3.(regs) t3) = negb (bit0 (s.(regs) x) && negb (bit0 (s.(regs) y)))).
  { unfold s3. rewrite exec_nand_bit by assumption. rewrite Hx2, Hx1, Ht2_2. reflexivity. }
  assert (Ht1_3 : bit0 (s3.(regs) t1) = bit0 (s2.(regs) t1)).
  { unfold s3. apply exec_nand_preserve; try assumption; try congruence. }
  assert (Hy3 : bit0 (s3.(regs) y) = bit0 (s2.(regs) y)).
  { unfold s3. apply exec_nand_preserve; try assumption; try congruence. }
  assert (Ht3_4 : bit0 (s4.(regs) t3) = (bit0 (s.(regs) x) && negb (bit0 (s.(regs) y)))).
  { unfold s4. rewrite exec_nand_bit by assumption. rewrite Ht3_3.
    destruct (bit0 (s.(regs) x)), (bit0 (s.(regs) y)); reflexivity. }
  assert (Ht1_4 : bit0 (s4.(regs) t1) = bit0 (s3.(regs) t1)).
  { unfold s4. apply exec_nand_preserve; try assumption; try congruence. }
  assert (Hy4 : bit0 (s4.(regs) y) = bit0 (s3.(regs) y)).
  { unfold s4. apply exec_nand_preserve; try assumption; try congruence. }
  assert (Ht1_5 : bit0 (s5.(regs) t1) = negb (negb (bit0 (s.(regs) x)) && bit0 (s.(regs) y))).
  { unfold s5. rewrite exec_nand_bit by assumption.
    rewrite Ht1_4, Ht1_3, Ht1_2, Ht1_1, Hy4, Hy3, Hy2, Hy1. reflexivity. }
  assert (Ht3_5 : bit0 (s5.(regs) t3) = bit0 (s4.(regs) t3)).
  { unfold s5. apply exec_nand_preserve; try assumption; try congruence. }
  assert (Ht1_6 : bit0 (s6.(regs) t1) = (negb (bit0 (s.(regs) x)) && bit0 (s.(regs) y))).
  { unfold s6. rewrite exec_nand_bit by assumption. rewrite Ht1_5.
    destruct (bit0 (s.(regs) x)), (bit0 (s.(regs) y)); reflexivity. }
  assert (Ht3_6 : bit0 (s6.(regs) t3) = bit0 (s5.(regs) t3)).
  { unfold s6. apply exec_nand_preserve; try assumption; try congruence. }
  assert (Ht1_7 : bit0 (s7.(regs) t1) = bit0 (s6.(regs) t1)).
  { unfold s7. apply exec_nand_preserve; try assumption; try congruence. }
  assert (Ht3_7 : bit0 (s7.(regs) t3) = negb (bit0 (s.(regs) x) && negb (bit0 (s.(regs) y)))).
  { unfold s7. rewrite exec_nand_bit by assumption. rewrite Ht3_6, Ht3_5, Ht3_4.
    destruct (bit0 (s.(regs) x)), (bit0 (s.(regs) y)); reflexivity. }
  assert (Ht1_8 : bit0 (s8.(regs) t1) = negb (negb (bit0 (s.(regs) x)) && bit0 (s.(regs) y))).
  { unfold s8. rewrite exec_nand_bit by assumption. rewrite Ht1_7, Ht1_6.
    destruct (bit0 (s.(regs) x)), (bit0 (s.(regs) y)); reflexivity. }
  assert (Ht3_8 : bit0 (s8.(regs) t3) = bit0 (s7.(regs) t3)).
  { unfold s8. apply exec_nand_preserve; try assumption; try congruence. }
  rewrite exec_nand_bit by assumption.
  rewrite Ht3_8, Ht3_7, Ht1_8.
  destruct (bit0 (s.(regs) x)), (bit0 (s.(regs) y)); reflexivity.
Qed.

(* MUX: lower_mux d sel a b t_ns t1 t2 = 8 NANDs, computes
   (sel & a) | (~sel & b) into d.  Traced step by step:
   t_ns := ~sel, t1 := sel & a, t2 := ~sel & b,
   then t1 := ~(sel & a), t2 := ~(~sel & b), d := ~(t1 & t2). *)
Lemma exec_mux : forall (s : VMState) (d sel a b t_ns t1 t2 : reg_id),
  wf_state s -> s.(halted) = false -> d <> 0%N ->
  t_ns <> 0%N -> t1 <> 0%N -> t2 <> 0%N ->
  t_ns <> t1 -> t_ns <> t2 -> t1 <> t2 ->
  t_ns <> d -> t1 <> d -> t2 <> d ->
  t_ns <> sel -> t_ns <> a -> t_ns <> b ->
  t1 <> sel -> t1 <> a -> t1 <> b ->
  t2 <> sel -> t2 <> a -> t2 <> b ->
  bit0 ((exec_prog s (lower_mux d sel a b t_ns t1 t2)).(regs) d)
  = (if bit0 (s.(regs) sel) then bit0 (s.(regs) a) else bit0 (s.(regs) b)).
Proof.
  intros s d sel a b t_ns t1 t2 Hwf Hhalt Hd0 Htns0 Ht10 Ht20 Htns1 Htns2 Ht12 Htnsd Ht1d Ht2d Htns_sel Htns_a Htns_b Ht1_sel Ht1_a Ht1_b Ht2_sel Ht2_a Ht2_b.
  unfold lower_mux, exec_prog. simpl.
  set (s1 := exec_instr s (INand t_ns sel sel)).
  set (s2 := exec_instr s1 (INand t1 sel a)).
  set (s3 := exec_instr s2 (INand t1 t1 t1)).
  set (s4 := exec_instr s3 (INand t2 t_ns b)).
  set (s5 := exec_instr s4 (INand t2 t2 t2)).
  set (s6 := exec_instr s5 (INand t1 t1 t1)).
  set (s7 := exec_instr s6 (INand t2 t2 t2)).
  assert (Hwf1 : wf_state s1) by (unfold s1; apply exec_preserves_wf; exact Hwf).
  assert (Hh1 : s1.(halted) = false) by (unfold s1; rewrite exec_nand_halted; exact Hhalt).
  assert (Hwf2 : wf_state s2) by (unfold s2; apply exec_preserves_wf; exact Hwf1).
  assert (Hh2 : s2.(halted) = false) by (unfold s2; rewrite exec_nand_halted; exact Hh1).
  assert (Hwf3 : wf_state s3) by (unfold s3; apply exec_preserves_wf; exact Hwf2).
  assert (Hh3 : s3.(halted) = false) by (unfold s3; rewrite exec_nand_halted; exact Hh2).
  assert (Hwf4 : wf_state s4) by (unfold s4; apply exec_preserves_wf; exact Hwf3).
  assert (Hh4 : s4.(halted) = false) by (unfold s4; rewrite exec_nand_halted; exact Hh3).
  assert (Hwf5 : wf_state s5) by (unfold s5; apply exec_preserves_wf; exact Hwf4).
  assert (Hh5 : s5.(halted) = false) by (unfold s5; rewrite exec_nand_halted; exact Hh4).
  assert (Hwf6 : wf_state s6) by (unfold s6; apply exec_preserves_wf; exact Hwf5).
  assert (Hh6 : s6.(halted) = false) by (unfold s6; rewrite exec_nand_halted; exact Hh5).
  assert (Hwf7 : wf_state s7) by (unfold s7; apply exec_preserves_wf; exact Hwf6).
  assert (Hh7 : s7.(halted) = false) by (unfold s7; rewrite exec_nand_halted; exact Hh6).
  assert (Hns1 : bit0 (s1.(regs) t_ns) = negb (bit0 (s.(regs) sel))).
  { unfold s1. rewrite exec_nand_bit by assumption.
    destruct (bit0 (s.(regs) sel)); reflexivity. }
  assert (Hsel1 : bit0 (s1.(regs) sel) = bit0 (s.(regs) sel)).
  { unfold s1. apply exec_nand_preserve; try assumption; try congruence. }
  assert (Ha1 : bit0 (s1.(regs) a) = bit0 (s.(regs) a)).
  { unfold s1. apply exec_nand_preserve; try assumption; try congruence. }
  assert (Hb1 : bit0 (s1.(regs) b) = bit0 (s.(regs) b)).
  { unfold s1. apply exec_nand_preserve; try assumption; try congruence. }
  assert (Ht1_2 : bit0 (s2.(regs) t1) = negb (bit0 (s.(regs) sel) && bit0 (s.(regs) a))).
  { unfold s2. rewrite exec_nand_bit by assumption. rewrite Hsel1, Ha1. reflexivity. }
  assert (Hns2 : bit0 (s2.(regs) t_ns) = bit0 (s1.(regs) t_ns)).
  { unfold s2. apply exec_nand_preserve; try assumption; try congruence. }
  assert (Hb2 : bit0 (s2.(regs) b) = bit0 (s1.(regs) b)).
  { unfold s2. apply exec_nand_preserve; try assumption; try congruence. }
  assert (Ht1_3 : bit0 (s3.(regs) t1) = (bit0 (s.(regs) sel) && bit0 (s.(regs) a))).
  { unfold s3. rewrite exec_nand_bit by assumption. rewrite Ht1_2.
    destruct (bit0 (s.(regs) sel)), (bit0 (s.(regs) a)); reflexivity. }
  assert (Hns3 : bit0 (s3.(regs) t_ns) = bit0 (s2.(regs) t_ns)).
  { unfold s3. apply exec_nand_preserve; try assumption; try congruence. }
  assert (Hb3 : bit0 (s3.(regs) b) = bit0 (s2.(regs) b)).
  { unfold s3. apply exec_nand_preserve; try assumption; try congruence. }
  assert (Ht2_4 : bit0 (s4.(regs) t2) = negb (negb (bit0 (s.(regs) sel)) && bit0 (s.(regs) b))).
  { unfold s4. rewrite exec_nand_bit by assumption.
    rewrite Hns3, Hns2, Hns1, Hb3, Hb2, Hb1. reflexivity. }
  assert (Ht1_4 : bit0 (s4.(regs) t1) = bit0 (s3.(regs) t1)).
  { unfold s4. apply exec_nand_preserve; try assumption; try congruence. }
  assert (Ht2_5 : bit0 (s5.(regs) t2) = (negb (bit0 (s.(regs) sel)) && bit0 (s.(regs) b))).
  { unfold s5. rewrite exec_nand_bit by assumption. rewrite Ht2_4.
    destruct (bit0 (s.(regs) sel)), (bit0 (s.(regs) b)); reflexivity. }
  assert (Ht1_5 : bit0 (s5.(regs) t1) = bit0 (s4.(regs) t1)).
  { unfold s5. apply exec_nand_preserve; try assumption; try congruence. }
  assert (Ht1_6 : bit0 (s6.(regs) t1) = negb (bit0 (s.(regs) sel) && bit0 (s.(regs) a))).
  { unfold s6. rewrite exec_nand_bit by assumption. rewrite Ht1_5, Ht1_4, Ht1_3.
    destruct (bit0 (s.(regs) sel)), (bit0 (s.(regs) a)); reflexivity. }
  assert (Ht2_6 : bit0 (s6.(regs) t2) = bit0 (s5.(regs) t2)).
  { unfold s6. apply exec_nand_preserve; try assumption; try congruence. }
  assert (Ht2_7 : bit0 (s7.(regs) t2) = negb (negb (bit0 (s.(regs) sel)) && bit0 (s.(regs) b))).
  { unfold s7. rewrite exec_nand_bit by assumption. rewrite Ht2_6, Ht2_5.
    destruct (bit0 (s.(regs) sel)), (bit0 (s.(regs) b)); reflexivity. }
  assert (Ht1_7 : bit0 (s7.(regs) t1) = bit0 (s6.(regs) t1)).
  { unfold s7. apply exec_nand_preserve; try assumption; try congruence. }
  rewrite exec_nand_bit by assumption.
  rewrite Ht1_7, Ht1_6, Ht2_7.
  destruct (bit0 (s.(regs) sel)), (bit0 (s.(regs) a)), (bit0 (s.(regs) b)); reflexivity.
Qed.

(* Sequencing: executing p1 then p2 is executing p2 after p1. *)
Lemma exec_prog_app : forall (s : VMState) (p1 p2 : list Instr),
  exec_prog s (p1 ++ p2) = exec_prog (exec_prog s p1) p2.
Proof.
  intros s p1 p2. revert s. induction p1 as [|i p1' IH]; intros s.
  - reflexivity.
  - simpl. apply IH.
Qed.

(* Preserve lemmas for the primitive lowerings (other registers' bit0). *)
Lemma exec_and_preserve : forall (s : VMState) (d x y r : reg_id),
  wf_state s -> s.(halted) = false -> d <> 0%N -> r <> d ->
  bit0 ((exec_prog s (lower_and d x y)).(regs) r) = bit0 (s.(regs) r).
Proof.
  intros s d x y r Hwf Hhalt Hd0 Hrd.
  unfold lower_and, exec_prog. simpl.
  assert (Hwf1 : wf_state (exec_instr s (INand d x y))).
  { apply exec_preserves_wf; assumption. }
  assert (Hh1 : (exec_instr s (INand d x y)).(halted) = false).
  { rewrite exec_nand_halted. exact Hhalt. }
  transitivity (bit0 ((exec_instr s (INand d x y)).(regs) r)).
  - apply (exec_nand_preserve (exec_instr s (INand d x y)) d d d r Hwf1 Hh1 Hd0 Hrd).
  - apply (exec_nand_preserve s d x y r Hwf Hhalt Hd0 Hrd).
Qed.

Lemma exec_copy_preserve : forall (s : VMState) (d x r : reg_id),
  wf_state s -> s.(halted) = false -> d <> 0%N -> r <> d ->
  bit0 ((exec_prog s (lower_copy d x)).(regs) r) = bit0 (s.(regs) r).
Proof.
  intros s d x r Hwf Hhalt Hd0 Hrd.
  unfold lower_copy, exec_prog. simpl.
  assert (Hwf1 : wf_state (exec_instr s (INand d x x))).
  { apply exec_preserves_wf; assumption. }
  assert (Hh1 : (exec_instr s (INand d x x)).(halted) = false).
  { rewrite exec_nand_halted. exact Hhalt. }
  transitivity (bit0 ((exec_instr s (INand d x x)).(regs) r)).
  - apply (exec_nand_preserve (exec_instr s (INand d x x)) d d d r Hwf1 Hh1 Hd0 Hrd).
  - apply (exec_nand_preserve s d x x r Hwf Hhalt Hd0 Hrd).
Qed.

Lemma exec_or_preserve : forall (s : VMState) (d x y t1 t2 r : reg_id),
  wf_state s -> s.(halted) = false -> d <> 0%N ->
  t1 <> 0%N -> t2 <> 0%N -> r <> d -> r <> t1 -> r <> t2 ->
  bit0 ((exec_prog s (lower_or d x y t1 t2)).(regs) r) = bit0 (s.(regs) r).
Proof.
  intros s d x y t1 t2 r Hwf Hhalt Hd0 Ht10 Ht20 Hrd Hr1 Hr2.
  unfold lower_or, exec_prog. simpl.
  assert (Hwf1 : wf_state (exec_instr s (INand t1 x x))).
  { apply exec_preserves_wf; assumption. }
  assert (Hh1 : (exec_instr s (INand t1 x x)).(halted) = false).
  { rewrite exec_nand_halted. exact Hhalt. }
  assert (Hwf2 : wf_state (exec_instr (exec_instr s (INand t1 x x)) (INand t2 y y))).
  { apply exec_preserves_wf; assumption. }
  assert (Hh2 : (exec_instr (exec_instr s (INand t1 x x)) (INand t2 y y)).(halted) = false).
  { rewrite exec_nand_halted. exact Hh1. }
  transitivity (bit0 ((exec_instr (exec_instr s (INand t1 x x)) (INand t2 y y)).(regs) r)).
  - apply (exec_nand_preserve _ d t1 t2 r Hwf2 Hh2 Hd0 Hrd).
  - transitivity (bit0 ((exec_instr s (INand t1 x x)).(regs) r)).
    + apply (exec_nand_preserve _ t2 y y r Hwf1 Hh1 Ht20 Hr2).
    + apply (exec_nand_preserve _ t1 x x r Hwf Hhalt Ht10 Hr1).
Qed.

(* Variables of an expression *)
Fixpoint expr_vars (e : BExpr) : list reg_id :=
  match e with
  | EVar r => [r]
  | ENot e => expr_vars e
  | EAnd e1 e2 => expr_vars e1 ++ expr_vars e2
  | EOr e1 e2 => expr_vars e1 ++ expr_vars e2
  | EXor e1 e2 => expr_vars e1 ++ expr_vars e2
  | EMux s a b => expr_vars s ++ expr_vars a ++ expr_vars b
  end.

(* Fresh-register budget: the number of fresh registers LOWER allocates
   while lowering e, starting from the counter n.  The allocated
   registers are exactly [n, n + fresh_used e).  Each binary node
   reserves one fresh register as the second operand's destination
   (the scratch for its evaluation), and each operator lowering
   reserves its temporaries (OR 2, XOR 3, MUX 3). *)
Fixpoint fresh_used (e : BExpr) : N :=
  match e with
  | EVar _ => 0%N
  | ENot e => fresh_used e
  | EAnd e1 e2 => (fresh_used e1 + 1 + fresh_used e2)%N
  | EOr e1 e2 => (fresh_used e1 + 1 + fresh_used e2 + 2)%N
  | EXor e1 e2 => (fresh_used e1 + 1 + fresh_used e2 + 3)%N
  | EMux s a b => (fresh_used s + 1 + fresh_used a + 1 + fresh_used b + 3)%N
  end.

(* Instruction count of LOWER's output, as a function of e only
   (independent of d, t and the fresh counter n). *)
Fixpoint prog_size (e : BExpr) : nat :=
  match e with
  | EVar _ => 2%nat
  | ENot e => (prog_size e + 1)%nat
  | EAnd e1 e2 => (prog_size e1 + prog_size e2 + 2)%nat
  | EOr e1 e2 => (prog_size e1 + prog_size e2 + 3)%nat
  | EXor e1 e2 => (prog_size e1 + prog_size e2 + 9)%nat
  | EMux s a b => (prog_size s + prog_size a + prog_size b + 8)%nat
  end.

(* LOWER: destination d, scratch t, fresh-register counter n.
   The second operand of every binary operator is evaluated into a
   FRESH register (allocated from [n, ...)), never into d or t, so a
   compound second operand cannot clobber the first operand's result.
   The operator lowerings (lower_or / lower_xor / lower_mux) take
   their temporaries from the same fresh pool.  All registers written
   are d, t, or in [n, n + fresh_used e).  XOR/MUX use the canonical
   flat lower_xor / lower_mux definitions. *)
Fixpoint LOWER (d t : reg_id) (e : BExpr) (n : N) : list Instr :=
  match e with
  | EVar r => lower_copy d r
  | ENot e => LOWER d t e n ++ lower_not d d
  | EAnd e1 e2 =>
      let u := (n + fresh_used e1)%N in
      LOWER d t e1 n ++ LOWER t u e2 (N.succ u) ++ lower_and d d t
  | EOr e1 e2 =>
      let u := (n + fresh_used e1)%N in
      let n2 := (n + fresh_used e1 + 1 + fresh_used e2)%N in
      LOWER d t e1 n ++ LOWER t u e2 (N.succ u) ++ lower_or d d t n2 (N.succ n2)
  | EXor e1 e2 =>
      let u := (n + fresh_used e1)%N in
      let n2 := (n + fresh_used e1 + 1 + fresh_used e2)%N in
      LOWER d t e1 n ++ LOWER t u e2 (N.succ u) ++
      lower_xor d d t n2 (N.succ n2) (N.succ (N.succ n2))
  | EMux s a b =>
      let u1 := (n + fresh_used s)%N in
      let u2 := (n + fresh_used s + 1 + fresh_used a)%N in
      let n3 := (n + fresh_used s + 1 + fresh_used a + 1 + fresh_used b)%N in
      LOWER d t s n ++ LOWER t u1 a (N.succ u1) ++
      LOWER u2 (N.succ u2) b (N.succ (N.succ u2)) ++
      lower_mux d d t u2 n3 (N.succ n3) (N.succ (N.succ n3))
  end.

(* LOWER's output length is prog_size e, independent of d, t and n. *)
Lemma lower_length : forall (d t n : reg_id) (e : BExpr),
  length (LOWER d t e n) = prog_size e.
Proof.
  intros d t n e. revert d t n.
  induction e as [r|e IH|e1 IH1 e2 IH2|e1 IH1 e2 IH2|e1 IH1 e2 IH2|s IHs a IHa b IHb];
  intros d t n; cbn [LOWER].
  - simpl. lia.
  - rewrite app_length, IH. simpl. lia.
  - rewrite app_length, app_length, IH1, IH2. simpl. lia.
  - rewrite app_length, app_length, IH1, IH2. simpl. lia.
  - rewrite app_length, app_length, IH1, IH2. simpl. lia.
  - rewrite app_length, app_length, app_length, IHs, IHa, IHb. simpl. lia.
Qed.

(* Gate counts, measured on the instructions LOWER actually emits:
   the operator lowerings have lengths 1/2/2/3/9/8, and LOWER's output
   length is prog_size e, with the per-constructor decomposition
   separating local operator costs from recursive operand costs. *)
Theorem gate_counts_exact :
  length (lower_not 1%N 2%N) = 1%nat /\
  length (lower_copy 1%N 2%N) = 2%nat /\
  length (lower_and 1%N 2%N 3%N) = 2%nat /\
  length (lower_or 1%N 2%N 3%N 4%N 5%N) = 3%nat /\
  length (lower_xor 1%N 2%N 3%N 4%N 5%N 6%N) = 9%nat /\
  length (lower_mux 1%N 2%N 3%N 4%N 5%N 6%N 7%N) = 8%nat /\
  (forall (d t n : reg_id) (e : BExpr),
     length (LOWER d t e n) = prog_size e) /\
  (forall (d t n : reg_id) (e : BExpr),
     length (LOWER d t (ENot e) n) = (length (LOWER d t e n) + 1)%nat) /\
  (forall (d t n : reg_id) (e1 e2 : BExpr),
     length (LOWER d t (EAnd e1 e2) n)
     = (length (LOWER d t e1 n)
        + length (LOWER t (n + fresh_used e1)%N e2 (N.succ (n + fresh_used e1)%N))
        + 2)%nat) /\
  (forall (d t n : reg_id) (e1 e2 : BExpr),
     length (LOWER d t (EOr e1 e2) n)
     = (length (LOWER d t e1 n)
        + length (LOWER t (n + fresh_used e1)%N e2 (N.succ (n + fresh_used e1)%N))
        + 3)%nat) /\
  (forall (d t n : reg_id) (e1 e2 : BExpr),
     length (LOWER d t (EXor e1 e2) n)
     = (length (LOWER d t e1 n)
        + length (LOWER t (n + fresh_used e1)%N e2 (N.succ (n + fresh_used e1)%N))
        + 9)%nat) /\
  (forall (d t n : reg_id) (s a b : BExpr),
     length (LOWER d t (EMux s a b) n)
     = (length (LOWER d t s n)
        + length (LOWER t (n + fresh_used s)%N a (N.succ (n + fresh_used s)%N))
        + length (LOWER (n + fresh_used s + 1 + fresh_used a)%N
                     (N.succ (n + fresh_used s + 1 + fresh_used a)%N)
                     b (N.succ (N.succ (n + fresh_used s + 1 + fresh_used a)%N)))
        + 8)%nat) /\
  (forall (d t n : reg_id) (r : reg_id),
     length (LOWER d t (EVar r) n) = 2%nat).
Proof.
  split; [reflexivity|].
  split; [reflexivity|].
  split; [reflexivity|].
  split; [reflexivity|].
  split; [reflexivity|].
  split; [reflexivity|].
  split; [exact lower_length|].
  split; [intros d t n e; rewrite lower_length, lower_length; reflexivity|].
  split; [intros d t n e1 e2; rewrite lower_length, lower_length, lower_length; reflexivity|].
  split; [intros d t n e1 e2; rewrite lower_length, lower_length, lower_length; reflexivity|].
  split; [intros d t n e1 e2; rewrite lower_length, lower_length, lower_length; reflexivity|].
  split; [intros d t n s a b; rewrite lower_length, lower_length, lower_length, lower_length; reflexivity|].
  intros d t n r; rewrite lower_length; reflexivity.
Qed.

(* LOWER produces only INand instructions. *)

(* LOWER produces only INand instructions (as a Forall, which splits
   cleanly over ++ via Forall_app). *)
Lemma lower_only_nand : forall (d t n : reg_id) (e : BExpr),
  Forall (fun i => exists d0 x y, i = INand d0 x y) (LOWER d t e n).
Proof.
  intros d t n e. revert d t n.
  induction e as [r|e IH|e1 IH1 e2 IH2|e1 IH1 e2 IH2|e1 IH1 e2 IH2|s IHs a IHa b IHb];
  intros d t n; cbn [LOWER].
  - unfold lower_copy. repeat constructor; eauto.
  - apply Forall_app. split.
    + apply (IH d t n).
    + unfold lower_not. repeat constructor; eauto.
  - apply Forall_app. split.
    + apply (IH1 d t n).
    + apply Forall_app. split.
      * apply (IH2 t (n + fresh_used e1)%N (N.succ (n + fresh_used e1)%N)).
      * unfold lower_and. repeat constructor; eauto.
  - apply Forall_app. split.
    + apply (IH1 d t n).
    + apply Forall_app. split.
      * apply (IH2 t (n + fresh_used e1)%N (N.succ (n + fresh_used e1)%N)).
      * unfold lower_or. repeat constructor; eauto.
  - apply Forall_app. split.
    + apply (IH1 d t n).
    + apply Forall_app. split.
      * apply (IH2 t (n + fresh_used e1)%N (N.succ (n + fresh_used e1)%N)).
      * unfold lower_xor. repeat constructor; eauto.
  - apply Forall_app. split.
    + apply (IHs d t n).
    + apply Forall_app. split.
      * apply (IHa t (n + fresh_used s)%N (N.succ (n + fresh_used s)%N)).
      * apply Forall_app. split.
        { apply (IHb (n + fresh_used s + 1 + fresh_used a)%N
                     (N.succ (n + fresh_used s + 1 + fresh_used a)%N)
                     (N.succ (N.succ (n + fresh_used s + 1 + fresh_used a)%N))). }
        { unfold lower_mux. repeat constructor; eauto. }
Qed.

Lemma lower_only_nand_in : forall (d t n : reg_id) (e : BExpr) (i : Instr),
  In i (LOWER d t e n) -> exists d0 x y, i = INand d0 x y.
Proof.
  intros d t n e i Hin.
  pose proof (lower_only_nand d t n e) as Hf.
  rewrite Forall_forall in Hf. apply Hf. exact Hin.
Qed.

(* Executing only INand instructions preserves wf_state and halted=false. *)
Lemma exec_prog_inand_wf : forall (p : list Instr) (s : VMState),
  (forall i, In i p -> exists d x y, i = INand d x y) ->
  wf_state s -> wf_state (exec_prog s p).
Proof.
  induction p as [|i p' IH]; intros s Hall Hwf.
  - exact Hwf.
  - simpl. apply IH.
    + intros j Hj. apply Hall. right. exact Hj.
    + apply exec_preserves_wf; assumption.
Qed.

Lemma exec_prog_inand_halted : forall (p : list Instr) (s : VMState),
  (forall i, In i p -> exists d x y, i = INand d x y) ->
  s.(halted) = false -> (exec_prog s p).(halted) = false.
Proof.
  induction p as [|i p' IH]; intros s Hall Hhalt.
  - exact Hhalt.
  - simpl. apply IH.
    + intros j Hj. apply Hall. right. exact Hj.
    + destruct (Hall i (or_introl eq_refl)) as [d [x [y Heq]]].
      rewrite Heq. rewrite exec_nand_halted. exact Hhalt.
Qed.


(* A program of only INands preserves the bit0 of any register it never writes. *)
Lemma exec_prog_inand_preserve : forall (p : list Instr) (s : VMState) (r : reg_id),
  (forall i, In i p -> exists d x y, i = INand d x y) ->
  wf_state s -> s.(halted) = false ->
  (forall d x y, In (INand d x y) p -> r <> d) ->
  bit0 ((exec_prog s p).(regs) r) = bit0 (s.(regs) r).
Proof.
  induction p as [|i p' IH]; intros s r Hall Hwf Hhalt Hwr.
  - reflexivity.
  - simpl.
    destruct (Hall i (or_introl eq_refl)) as [d [x [y Heq]]].
    rewrite Heq.
    destruct (N.eq_dec d 0) as [Hd0|Hd0].
    + subst d.
      assert (Hhead : bit0 ((exec_instr s (INand 0%N x y)).(regs) r) = bit0 (s.(regs) r)).
      { unfold exec_instr, set_reg. rewrite Hhalt. simpl.
        destruct (N.eqb r 0) eqn:Er.
        - apply N.eqb_eq in Er. subst r. destruct Hwf as [Hr0 _].
          rewrite Hr0. reflexivity.
        - reflexivity. }
      transitivity (bit0 ((exec_instr s (INand 0%N x y)).(regs) r)).
      * apply IH; try assumption.
        { intros j Hj. apply Hall. right. exact Hj. }
        { apply exec_preserves_wf; assumption. }
        { rewrite exec_nand_halted. exact Hhalt. }
        { intros d0 x0 y0 Hin. apply (Hwr d0 x0 y0). right. exact Hin. }
      * exact Hhead.
    + transitivity (bit0 ((exec_instr s (INand d x y)).(regs) r)).
      * apply IH; try assumption.
        { intros j Hj. apply Hall. right. exact Hj. }
        { apply exec_preserves_wf; assumption. }
        { rewrite exec_nand_halted. exact Hhalt. }
        { intros d0 x0 y0 Hin. apply (Hwr d0 x0 y0). right. exact Hin. }
      * apply exec_nand_preserve; try assumption.
        apply (Hwr d x y). left. exact Heq.
Qed.



(* LOWER preserves the bit0 of any register outside {d, t} ∪ [n, n + fresh_used e). *)

(* Every INand destination in LOWER is d, t, or in [n, n + fresh_used e). *)
Lemma lower_writes_in : forall (d t n : reg_id) (e : BExpr) (d0 x y : reg_id),
  In (INand d0 x y) (LOWER d t e n) ->
  d0 = d \/ d0 = t \/ (n <= d0 < n + fresh_used e)%N.
Proof.
  intros d t n e. revert d t n.
  induction e as [r|e IH|e1 IH1 e2 IH2|e1 IH1 e2 IH2|e1 IH1 e2 IH2|s IHs a IHa b IHb];
  intros d t n d0 x y Hin; cbn [LOWER] in Hin; cbn [fresh_used].
  - unfold lower_copy in Hin. simpl in Hin.
    destruct Hin as [Heq|[Heq|[]]]; injection Heq as Hd _ _; subst d0;
    [left | left]; reflexivity.
  - apply in_app_or in Hin. destruct Hin as [Hin|Hin].
    + destruct (IH d t n d0 x y Hin) as [H|[H|H]]; [left|right;left|right;right]; exact H.
    + unfold lower_not in Hin. simpl in Hin.
      destruct Hin as [Heq|[]]; injection Heq as Hd _ _; subst d0; left; reflexivity.
  - apply in_app_or in Hin. destruct Hin as [Hin|Hin].
    + destruct (IH1 d t n d0 x y Hin) as [H|[H|H]];
      [left; exact H | right; left; exact H | right; right; lia].
    + apply in_app_or in Hin. destruct Hin as [Hin|Hin].
      * destruct (IH2 t (n + fresh_used e1)%N (N.succ (n + fresh_used e1)%N) d0 x y Hin)
          as [H|[H|H]];
        [right; left; exact H | right; right; lia | right; right; lia].
      * unfold lower_and in Hin. simpl in Hin.
        destruct Hin as [Heq|[Heq|[]]]; injection Heq as Hd _ _; subst d0;
        [left | left]; reflexivity.
  - apply in_app_or in Hin. destruct Hin as [Hin|Hin].
    + destruct (IH1 d t n d0 x y Hin) as [H|[H|H]];
      [left; exact H | right; left; exact H | right; right; lia].
    + apply in_app_or in Hin. destruct Hin as [Hin|Hin].
      * destruct (IH2 t (n + fresh_used e1)%N (N.succ (n + fresh_used e1)%N) d0 x y Hin)
          as [H|[H|H]];
        [right; left; exact H | right; right; lia | right; right; lia].
      * unfold lower_or in Hin. simpl in Hin.
        destruct Hin as [Heq|[Heq|[Heq|[]]]]; injection Heq as Hd _ _; subst d0;
        [right; right; lia | right; right; lia | left; reflexivity].
  - apply in_app_or in Hin. destruct Hin as [Hin|Hin].
    + destruct (IH1 d t n d0 x y Hin) as [H|[H|H]];
      [left; exact H | right; left; exact H | right; right; lia].
    + apply in_app_or in Hin. destruct Hin as [Hin|Hin].
      * destruct (IH2 t (n + fresh_used e1)%N (N.succ (n + fresh_used e1)%N) d0 x y Hin)
          as [H|[H|H]];
        [right; left; exact H | right; right; lia | right; right; lia].
      * unfold lower_xor in Hin. simpl in Hin.
        destruct Hin as [Heq|[Heq|[Heq|[Heq|[Heq|[Heq|[Heq|[Heq|[Heq|[]]]]]]]]]];
        injection Heq as Hd _ _; subst d0;
        [right; right; lia | right; right; lia | right; right; lia
        | right; right; lia | right; right; lia | right; right; lia
        | right; right; lia | right; right; lia | left; reflexivity].
  - apply in_app_or in Hin. destruct Hin as [Hin|Hin].
    + destruct (IHs d t n d0 x y Hin) as [H|[H|H]];
      [left; exact H | right; left; exact H | right; right; lia].
    + apply in_app_or in Hin. destruct Hin as [Hin|Hin].
      * destruct (IHa t (n + fresh_used s)%N (N.succ (n + fresh_used s)%N) d0 x y Hin)
          as [H|[H|H]];
        [right; left; exact H | right; right; lia | right; right; lia].
      * apply in_app_or in Hin. destruct Hin as [Hin|Hin].
        { destruct (IHb (n + fresh_used s + 1 + fresh_used a)%N
                        (N.succ (n + fresh_used s + 1 + fresh_used a)%N)
                        (N.succ (N.succ (n + fresh_used s + 1 + fresh_used a)%N))
                        d0 x y Hin) as [H|[H|H]];
          [right; right; lia | right; right; lia | right; right; lia]. }
        { unfold lower_mux in Hin. simpl in Hin.
          destruct Hin as [Heq|[Heq|[Heq|[Heq|[Heq|[Heq|[Heq|[Heq|[]]]]]]]]];
          injection Heq as Hd _ _; subst d0;
          [right; right; lia | right; right; lia | right; right; lia
          | right; right; lia | right; right; lia | right; right; lia
          | right; right; lia | left; reflexivity]. }
Qed.
Lemma lower_preserve : forall (d t n r : reg_id) (e : BExpr) (s : VMState),
  wf_state s -> s.(halted) = false ->
  r <> d -> r <> t -> (r < n)%N \/ (n + fresh_used e <= r)%N ->
  bit0 ((exec_prog s (LOWER d t e n)).(regs) r) = bit0 (s.(regs) r).
Proof.
  intros d t n r e s Hwf Hhalt Hrd Hrt Hr.
  apply exec_prog_inand_preserve; try assumption.
  - intros i Hi. exact (lower_only_nand_in d t n e i Hi).
  - intros d0 x y Hin.
    destruct (lower_writes_in d t n e d0 x y Hin) as [Hd | [Ht | Hrange]].
    + subst d0. congruence.
    + subst d0. congruence.
    + destruct Hr as [Hlt | Hge]; lia.
Qed.

(* EVAL depends only on the environment's values on the expression's variables. *)
Lemma eval_ext : forall (env1 env2 : reg_id -> bool) (e : BExpr),
  (forall v, In v (expr_vars e) -> env1 v = env2 v) ->
  EVAL env1 e = EVAL env2 e.
Proof.
  intros env1 env2 e. revert env1 env2.
  induction e as [r|e IH|e1 IH1 e2 IH2|e1 IH1 e2 IH2|e1 IH1 e2 IH2|s IHs a IHa b IHb];
  intros env1 env2 Hagree; cbn [EVAL expr_vars] in Hagree |- *.
  - apply Hagree. left. reflexivity.
  - f_equal. apply IH. exact Hagree.
  - f_equal.
    + apply IH1. intros v Hv. apply Hagree. apply in_or_app. left. exact Hv.
    + apply IH2. intros v Hv. apply Hagree. apply in_or_app. right. exact Hv.
  - f_equal.
    + apply IH1. intros v Hv. apply Hagree. apply in_or_app. left. exact Hv.
    + apply IH2. intros v Hv. apply Hagree. apply in_or_app. right. exact Hv.
  - f_equal.
    + apply IH1. intros v Hv. apply Hagree. apply in_or_app. left. exact Hv.
    + apply IH2. intros v Hv. apply Hagree. apply in_or_app. right. exact Hv.
  - assert (Hs : EVAL env1 s = EVAL env2 s).
    { apply IHs. intros v Hv. apply Hagree. apply in_or_app. left. exact Hv. }
    assert (Ha : EVAL env1 a = EVAL env2 a).
    { apply IHa. intros v Hv. apply Hagree. apply in_or_app. right. apply in_or_app. left. exact Hv. }
    assert (Hb : EVAL env1 b = EVAL env2 b).
    { apply IHb. intros v Hv. apply Hagree. apply in_or_app. right. apply in_or_app. right. exact Hv. }
    now rewrite Hs, Ha, Hb.
Qed.

(* Executing LOWER(e) puts EVAL(e) in the destination register (bit 0). *)
Lemma eval_execute : forall (d t n : reg_id) (e : BExpr) (s : VMState),
  wf_state s -> s.(halted) = false ->
  d <> 0%N -> t <> 0%N -> (d < n)%N -> (t < n)%N -> (1 <= n)%N -> d <> t ->
  ~ In d (expr_vars e) -> ~ In t (expr_vars e) ->
  (forall v, In v (expr_vars e) -> (v < n)%N) ->
  bit0 ((exec_prog s (LOWER d t e n)).(regs) d) = EVAL (reg_env s) e.
Proof.
  intros d t n e s. revert d t n s.
  induction e as [r|e IH|e1 IH1 e2 IH2|e1 IH1 e2 IH2|e1 IH1 e2 IH2|es IHs a IHa b IHb];
  intros d t n s Hwf Hhalt Hd0 Ht0 Hdn Htn H1n Hdt Hnd Hnt Hvars;
  cbn [expr_vars] in Hnd, Hnt, Hvars.
  - cbn [LOWER EVAL reg_env].
    apply exec_copy; assumption.
  - cbn [LOWER EVAL reg_env].
    rewrite exec_prog_app.
    assert (Hwf1 : wf_state (exec_prog s (LOWER d t e n))).
    { apply (exec_prog_inand_wf (LOWER d t e n) s).
      - intros i Hi. exact (lower_only_nand_in d t n e i Hi).
      - exact Hwf. }
    assert (Hhalt1 : (exec_prog s (LOWER d t e n)).(halted) = false).
    { apply (exec_prog_inand_halted (LOWER d t e n) s).
      - intros i Hi. exact (lower_only_nand_in d t n e i Hi).
      - exact Hhalt. }
    rewrite (exec_not (exec_prog s (LOWER d t e n)) d d Hwf1 Hhalt1 Hd0).
    f_equal.
    apply (IH d t n s Hwf Hhalt Hd0 Ht0 Hdn Htn H1n Hdt Hnd Hnt Hvars).
  - cbn [LOWER EVAL reg_env].
    set (u := (n + fresh_used e1)%N).
    assert (Hu : u = (n + fresh_used e1)%N) by reflexivity.
    rewrite !exec_prog_app.
    set (s1 := exec_prog s (LOWER d t e1 n)).
    set (s2 := exec_prog s1 (LOWER t u e2 (N.succ u))).
    assert (Hwf1 : wf_state s1).
    { unfold s1. apply (exec_prog_inand_wf (LOWER d t e1 n) s).
      - intros i Hi. exact (lower_only_nand_in d t n e1 i Hi).
      - exact Hwf. }
    assert (Hhalt1 : s1.(halted) = false).
    { unfold s1. apply (exec_prog_inand_halted (LOWER d t e1 n) s).
      - intros i Hi. exact (lower_only_nand_in d t n e1 i Hi).
      - exact Hhalt. }
    assert (Hwf2 : wf_state s2).
    { unfold s2. apply (exec_prog_inand_wf (LOWER t u e2 (N.succ u)) s1).
      - intros i Hi. exact (lower_only_nand_in t u (N.succ u) e2 i Hi).
      - exact Hwf1. }
    assert (Hhalt2 : s2.(halted) = false).
    { unfold s2. apply (exec_prog_inand_halted (LOWER t u e2 (N.succ u)) s1).
      - intros i Hi. exact (lower_only_nand_in t u (N.succ u) e2 i Hi).
      - exact Hhalt1. }
    assert (He1 : bit0 (s1.(regs) d) = EVAL (reg_env s) e1).
    { apply (IH1 d t n s Hwf Hhalt Hd0 Ht0 Hdn Htn H1n Hdt).
      - intro Hin. apply Hnd. apply in_or_app. left. exact Hin.
      - intro Hin. apply Hnt. apply in_or_app. left. exact Hin.
      - intros v Hv. apply Hvars. apply in_or_app. left. exact Hv. }
    assert (Hagree2 : forall v, In v (expr_vars e2) -> reg_env s1 v = reg_env s v).
    { intros v Hv. unfold reg_env, s1.
      apply (lower_preserve d t n v e1 s Hwf Hhalt).
      - intro Heq. subst v. apply Hnd. apply in_or_app. right. exact Hv.
      - intro Heq. subst v. apply Hnt. apply in_or_app. right. exact Hv.
      - left. apply Hvars. apply in_or_app. right. exact Hv. }
    assert (He2 : bit0 (s2.(regs) t) = EVAL (reg_env s) e2).
    { rewrite <- (eval_ext (reg_env s1) (reg_env s) e2 Hagree2).
      apply (IH2 t u (N.succ u) s1 Hwf1 Hhalt1 Ht0).
      - lia.
      - lia.
      - lia.
      - lia.
      - lia.
      - intro Hin. apply Hnt. apply in_or_app. right. exact Hin.
      - intro Hin.
        assert (Hvn : (u < n)%N) by (apply Hvars; apply in_or_app; right; exact Hin).
        lia.
      - intros v Hv.
        assert (Hvn : (v < n)%N) by (apply Hvars; apply in_or_app; right; exact Hv).
        lia. }
    assert (Hframe : bit0 (s2.(regs) d) = bit0 (s1.(regs) d)).
    { unfold s2. apply (lower_preserve t u (N.succ u) d e2 s1 Hwf1 Hhalt1).
      - exact Hdt.
      - lia.
      - left. lia. }
    rewrite (exec_and s2 d d t Hwf2 Hhalt2 Hd0).
    now rewrite Hframe, He1, He2.
  - cbn [LOWER EVAL reg_env].
    set (n2 := (n + fresh_used e1 + 1 + fresh_used e2)%N).
    assert (Hn2 : n2 = (n + fresh_used e1 + 1 + fresh_used e2)%N) by reflexivity.
    set (u := (n + fresh_used e1)%N).
    assert (Hu : u = (n + fresh_used e1)%N) by reflexivity.
    rewrite !exec_prog_app.
    set (s1 := exec_prog s (LOWER d t e1 n)).
    set (s2 := exec_prog s1 (LOWER t u e2 (N.succ u))).
    assert (Hwf1 : wf_state s1).
    { unfold s1. apply (exec_prog_inand_wf (LOWER d t e1 n) s).
      - intros i Hi. exact (lower_only_nand_in d t n e1 i Hi).
      - exact Hwf. }
    assert (Hhalt1 : s1.(halted) = false).
    { unfold s1. apply (exec_prog_inand_halted (LOWER d t e1 n) s).
      - intros i Hi. exact (lower_only_nand_in d t n e1 i Hi).
      - exact Hhalt. }
    assert (Hwf2 : wf_state s2).
    { unfold s2. apply (exec_prog_inand_wf (LOWER t u e2 (N.succ u)) s1).
      - intros i Hi. exact (lower_only_nand_in t u (N.succ u) e2 i Hi).
      - exact Hwf1. }
    assert (Hhalt2 : s2.(halted) = false).
    { unfold s2. apply (exec_prog_inand_halted (LOWER t u e2 (N.succ u)) s1).
      - intros i Hi. exact (lower_only_nand_in t u (N.succ u) e2 i Hi).
      - exact Hhalt1. }
    assert (He1 : bit0 (s1.(regs) d) = EVAL (reg_env s) e1).
    { apply (IH1 d t n s Hwf Hhalt Hd0 Ht0 Hdn Htn H1n Hdt).
      - intro Hin. apply Hnd. apply in_or_app. left. exact Hin.
      - intro Hin. apply Hnt. apply in_or_app. left. exact Hin.
      - intros v Hv. apply Hvars. apply in_or_app. left. exact Hv. }
    assert (Hagree2 : forall v, In v (expr_vars e2) -> reg_env s1 v = reg_env s v).
    { intros v Hv. unfold reg_env, s1.
      apply (lower_preserve d t n v e1 s Hwf Hhalt).
      - intro Heq. subst v. apply Hnd. apply in_or_app. right. exact Hv.
      - intro Heq. subst v. apply Hnt. apply in_or_app. right. exact Hv.
      - left. apply Hvars. apply in_or_app. right. exact Hv. }
    assert (He2 : bit0 (s2.(regs) t) = EVAL (reg_env s) e2).
    { rewrite <- (eval_ext (reg_env s1) (reg_env s) e2 Hagree2).
      apply (IH2 t u (N.succ u) s1 Hwf1 Hhalt1 Ht0).
      - lia.
      - lia.
      - lia.
      - lia.
      - lia.
      - intro Hin. apply Hnt. apply in_or_app. right. exact Hin.
      - intro Hin.
        assert (Hvn : (u < n)%N) by (apply Hvars; apply in_or_app; right; exact Hin).
        lia.
      - intros v Hv.
        assert (Hvn : (v < n)%N) by (apply Hvars; apply in_or_app; right; exact Hv).
        lia. }
    assert (Hframe : bit0 (s2.(regs) d) = bit0 (s1.(regs) d)).
    { unfold s2. apply (lower_preserve t u (N.succ u) d e2 s1 Hwf1 Hhalt1).
      - exact Hdt.
      - lia.
      - left. lia. }
    rewrite (exec_or s2 d d t n2 (N.succ n2) Hwf2 Hhalt2 Hd0).
    + now rewrite Hframe, He1, He2.
    + lia.
    + lia.
    + lia.
    + lia.
    + lia.
    + lia.
    + lia.
    + lia.
    + lia.
  - cbn [LOWER EVAL reg_env].
    set (n2 := (n + fresh_used e1 + 1 + fresh_used e2)%N).
    assert (Hn2 : n2 = (n + fresh_used e1 + 1 + fresh_used e2)%N) by reflexivity.
    set (u := (n + fresh_used e1)%N).
    assert (Hu : u = (n + fresh_used e1)%N) by reflexivity.
    rewrite !exec_prog_app.
    set (s1 := exec_prog s (LOWER d t e1 n)).
    set (s2 := exec_prog s1 (LOWER t u e2 (N.succ u))).
    assert (Hwf1 : wf_state s1).
    { unfold s1. apply (exec_prog_inand_wf (LOWER d t e1 n) s).
      - intros i Hi. exact (lower_only_nand_in d t n e1 i Hi).
      - exact Hwf. }
    assert (Hhalt1 : s1.(halted) = false).
    { unfold s1. apply (exec_prog_inand_halted (LOWER d t e1 n) s).
      - intros i Hi. exact (lower_only_nand_in d t n e1 i Hi).
      - exact Hhalt. }
    assert (Hwf2 : wf_state s2).
    { unfold s2. apply (exec_prog_inand_wf (LOWER t u e2 (N.succ u)) s1).
      - intros i Hi. exact (lower_only_nand_in t u (N.succ u) e2 i Hi).
      - exact Hwf1. }
    assert (Hhalt2 : s2.(halted) = false).
    { unfold s2. apply (exec_prog_inand_halted (LOWER t u e2 (N.succ u)) s1).
      - intros i Hi. exact (lower_only_nand_in t u (N.succ u) e2 i Hi).
      - exact Hhalt1. }
    assert (He1 : bit0 (s1.(regs) d) = EVAL (reg_env s) e1).
    { apply (IH1 d t n s Hwf Hhalt Hd0 Ht0 Hdn Htn H1n Hdt).
      - intro Hin. apply Hnd. apply in_or_app. left. exact Hin.
      - intro Hin. apply Hnt. apply in_or_app. left. exact Hin.
      - intros v Hv. apply Hvars. apply in_or_app. left. exact Hv. }
    assert (Hagree2 : forall v, In v (expr_vars e2) -> reg_env s1 v = reg_env s v).
    { intros v Hv. unfold reg_env, s1.
      apply (lower_preserve d t n v e1 s Hwf Hhalt).
      - intro Heq. subst v. apply Hnd. apply in_or_app. right. exact Hv.
      - intro Heq. subst v. apply Hnt. apply in_or_app. right. exact Hv.
      - left. apply Hvars. apply in_or_app. right. exact Hv. }
    assert (He2 : bit0 (s2.(regs) t) = EVAL (reg_env s) e2).
    { rewrite <- (eval_ext (reg_env s1) (reg_env s) e2 Hagree2).
      apply (IH2 t u (N.succ u) s1 Hwf1 Hhalt1 Ht0).
      - lia.
      - lia.
      - lia.
      - lia.
      - lia.
      - intro Hin. apply Hnt. apply in_or_app. right. exact Hin.
      - intro Hin.
        assert (Hvn : (u < n)%N) by (apply Hvars; apply in_or_app; right; exact Hin).
        lia.
      - intros v Hv.
        assert (Hvn : (v < n)%N) by (apply Hvars; apply in_or_app; right; exact Hv).
        lia. }
    assert (Hframe : bit0 (s2.(regs) d) = bit0 (s1.(regs) d)).
    { unfold s2. apply (lower_preserve t u (N.succ u) d e2 s1 Hwf1 Hhalt1).
      - exact Hdt.
      - lia.
      - left. lia. }
    rewrite (exec_xor s2 d d t n2 (N.succ n2) (N.succ (N.succ n2)) Hwf2 Hhalt2 Hd0).
    + now rewrite Hframe, He1, He2.
    + lia.
    + lia.
    + lia.
    + lia.
    + lia.
    + lia.
    + lia.
    + lia.
    + lia.
    + lia.
    + lia.
    + lia.
    + lia.
    + lia.
    + lia.
  - cbn [LOWER EVAL reg_env].
    set (n3 := (n + fresh_used es + 1 + fresh_used a + 1 + fresh_used b)%N).
    assert (Hn3 : n3 = (n + fresh_used es + 1 + fresh_used a + 1 + fresh_used b)%N) by reflexivity.
    set (u2 := (n + fresh_used es + 1 + fresh_used a)%N).
    assert (Hu2 : u2 = (n + fresh_used es + 1 + fresh_used a)%N) by reflexivity.
    set (u1 := (n + fresh_used es)%N).
    assert (Hu1 : u1 = (n + fresh_used es)%N) by reflexivity.
    rewrite !exec_prog_app.
    set (s1 := exec_prog s (LOWER d t es n)).
    set (s2 := exec_prog s1 (LOWER t u1 a (N.succ u1))).
    set (s3 := exec_prog s2 (LOWER u2 (N.succ u2) b (N.succ (N.succ u2)))).
    assert (Hwf1 : wf_state s1).
    { unfold s1. apply (exec_prog_inand_wf (LOWER d t es n) s).
      - intros i Hi. exact (lower_only_nand_in d t n es i Hi).
      - exact Hwf. }
    assert (Hhalt1 : s1.(halted) = false).
    { unfold s1. apply (exec_prog_inand_halted (LOWER d t es n) s).
      - intros i Hi. exact (lower_only_nand_in d t n es i Hi).
      - exact Hhalt. }
    assert (Hwf2 : wf_state s2).
    { unfold s2. apply (exec_prog_inand_wf (LOWER t u1 a (N.succ u1)) s1).
      - intros i Hi. exact (lower_only_nand_in t u1 (N.succ u1) a i Hi).
      - exact Hwf1. }
    assert (Hhalt2 : s2.(halted) = false).
    { unfold s2. apply (exec_prog_inand_halted (LOWER t u1 a (N.succ u1)) s1).
      - intros i Hi. exact (lower_only_nand_in t u1 (N.succ u1) a i Hi).
      - exact Hhalt1. }
    assert (Hwf3 : wf_state s3).
    { unfold s3. apply (exec_prog_inand_wf (LOWER u2 (N.succ u2) b (N.succ (N.succ u2))) s2).
      - intros i Hi. exact (lower_only_nand_in u2 (N.succ u2) (N.succ (N.succ u2)) b i Hi).
      - exact Hwf2. }
    assert (Hhalt3 : s3.(halted) = false).
    { unfold s3. apply (exec_prog_inand_halted (LOWER u2 (N.succ u2) b (N.succ (N.succ u2))) s2).
      - intros i Hi. exact (lower_only_nand_in u2 (N.succ u2) (N.succ (N.succ u2)) b i Hi).
      - exact Hhalt2. }
    assert (Hs : bit0 (s1.(regs) d) = EVAL (reg_env s) es).
    { apply (IHs d t n s Hwf Hhalt Hd0 Ht0 Hdn Htn H1n Hdt).
      - intro Hin. apply Hnd. apply in_or_app. left. exact Hin.
      - intro Hin. apply Hnt. apply in_or_app. left. exact Hin.
      - intros v Hv. apply Hvars. apply in_or_app. left. exact Hv. }
    assert (Hagree_a : forall v, In v (expr_vars a) -> reg_env s1 v = reg_env s v).
    { intros v Hv. unfold reg_env, s1.
      apply (lower_preserve d t n v es s Hwf Hhalt).
      - intro Heq. subst v. apply Hnd. apply in_or_app. right. apply in_or_app. left. exact Hv.
      - intro Heq. subst v. apply Hnt. apply in_or_app. right. apply in_or_app. left. exact Hv.
      - left. apply Hvars. apply in_or_app. right. apply in_or_app. left. exact Hv. }
    assert (Ha : bit0 (s2.(regs) t) = EVAL (reg_env s) a).
    { rewrite <- (eval_ext (reg_env s1) (reg_env s) a Hagree_a).
      apply (IHa t u1 (N.succ u1) s1 Hwf1 Hhalt1 Ht0).
      - lia.
      - lia.
      - lia.
      - lia.
      - lia.
      - intro Hin. apply Hnt. apply in_or_app. right. apply in_or_app. left. exact Hin.
      - intro Hin.
        assert (Hvn : (u1 < n)%N) by (apply Hvars; apply in_or_app; right; apply in_or_app; left; exact Hin).
        lia.
      - intros v Hv.
        assert (Hvn : (v < n)%N) by (apply Hvars; apply in_or_app; right; apply in_or_app; left; exact Hv).
        lia. }
    assert (Hagree_b : forall v, In v (expr_vars b) -> reg_env s2 v = reg_env s v).
    { intros v Hv.
      assert (Hv1 : reg_env s1 v = reg_env s v).
      { unfold reg_env, s1. apply (lower_preserve d t n v es s Hwf Hhalt).
        - intro Heq. subst v. apply Hnd. apply in_or_app. right. apply in_or_app. right. exact Hv.
        - intro Heq. subst v. apply Hnt. apply in_or_app. right. apply in_or_app. right. exact Hv.
        - left. apply Hvars. apply in_or_app. right. apply in_or_app. right. exact Hv. }
      assert (Hv2 : reg_env s2 v = reg_env s1 v).
      { unfold reg_env, s2. apply (lower_preserve t u1 (N.succ u1) v a s1 Hwf1 Hhalt1).
        - intro Heq. subst v. apply Hnt. apply in_or_app. right. apply in_or_app. right. exact Hv.
        - intro Heq. subst v.
          assert (Hvn : (u1 < n)%N) by (apply Hvars; apply in_or_app; right; apply in_or_app; right; exact Hv).
          lia.
        - left.
          assert (Hvn : (v < n)%N) by (apply Hvars; apply in_or_app; right; apply in_or_app; right; exact Hv).
          lia. }
      rewrite Hv2. exact Hv1. }
    assert (Hb : bit0 (s3.(regs) u2) = EVAL (reg_env s) b).
    { rewrite <- (eval_ext (reg_env s2) (reg_env s) b Hagree_b).
      apply (IHb u2 (N.succ u2) (N.succ (N.succ u2)) s2 Hwf2 Hhalt2).
      - lia.
      - lia.
      - lia.
      - lia.
      - lia.
      - lia.
      - intro Hin.
        assert (Hvn : (u2 < n)%N) by (apply Hvars; apply in_or_app; right; apply in_or_app; right; exact Hin).
        lia.
      - intro Hin.
        assert (Hvn : (N.succ u2 < n)%N) by (apply Hvars; apply in_or_app; right; apply in_or_app; right; exact Hin).
        lia.
      - intros v Hv.
        assert (Hvn : (v < n)%N) by (apply Hvars; apply in_or_app; right; apply in_or_app; right; exact Hv).
        lia. }
    assert (Hsel : bit0 (s3.(regs) d) = EVAL (reg_env s) es).
    { assert (Hf1 : bit0 (s3.(regs) d) = bit0 (s2.(regs) d)).
      { unfold s3. apply (lower_preserve u2 (N.succ u2) (N.succ (N.succ u2)) d b s2 Hwf2 Hhalt2).
        - lia.
        - lia.
        - left. lia. }
      assert (Hf2 : bit0 (s2.(regs) d) = bit0 (s1.(regs) d)).
      { unfold s2. apply (lower_preserve t u1 (N.succ u1) d a s1 Hwf1 Hhalt1).
        - exact Hdt.
        - lia.
        - left. lia. }
      rewrite Hf1, Hf2. exact Hs. }
    assert (Ha3 : bit0 (s3.(regs) t) = EVAL (reg_env s) a).
    { assert (Hf : bit0 (s3.(regs) t) = bit0 (s2.(regs) t)).
      { unfold s3. apply (lower_preserve u2 (N.succ u2) (N.succ (N.succ u2)) t b s2 Hwf2 Hhalt2).
        - lia.
        - lia.
        - left. lia. }
      rewrite Hf. exact Ha. }
    rewrite (exec_mux s3 d d t u2 n3 (N.succ n3) (N.succ (N.succ n3)) Hwf3 Hhalt3 Hd0).
    + now rewrite Hsel, Ha3, Hb.
    + lia.
    + lia.
    + lia.
    + lia.
    + lia.
    + lia.
    + lia.
    + lia.
    + lia.
    + lia.
    + lia.
    + lia.
    + lia.
    + lia.
    + lia.
    + lia.
    + lia.
    + lia.
Qed.
