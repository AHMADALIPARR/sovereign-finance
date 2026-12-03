(* Phase 12 Tier A — Coq theorems for the Wolfram x Q-lambda frontend.
   Three obligations from phase-12-charter.md section 7:
     (1) symbolic evaluation correctness (simplify preserves seval;
         derivative power rule and linearity, as evaluation equalities);
     (2) Born-rule normalization and norm preservation under the
         rational gates X and CNOT;
     (3) no-cloning (restricted, real amplitudes): no linear map clones
         both |0> and the rational state (3/5)|0> + (4/5)|1>.
   Amplitudes are rational (Q) so that no real-number axioms are needed.
   The Bell-state amplitudes 1/sqrt(2) are irrational and are NOT
   represented here; the theorems are about the rules, not about a
   specific irrational state. No Admitted. No custom axioms. *)

Require Import QArith.
Require Import Setoid.
Require Import List.
Import ListNotations.

Open Scope Q_scope.

(* ---------- 1. Symbolic expressions (SExpr over Q) ---------- *)

(* Variables are natural-number indices (no string library needed). *)
Inductive sexpr : Type :=
| SConst : Q -> sexpr
| SVar : nat -> sexpr
| SAdd : sexpr -> sexpr -> sexpr
| SMul : sexpr -> sexpr -> sexpr
| SPow : sexpr -> nat -> sexpr.

(* Exact evaluation under a total variable environment. *)
Fixpoint seval (e : sexpr) (env : nat -> Q) : Q :=
  match e with
  | SConst q => q
  | SVar n => env n
  | SAdd a b => seval a env + seval b env
  | SMul a b => seval a env * seval b env
  | SPow a n => Qpower (seval a env) (Z.of_nat n)
  end.

(* Constant folding and identity elimination (mirrors symbolic.hpp). *)
Fixpoint simplify (e : sexpr) : sexpr :=
  match e with
  | SConst q => SConst q
  | SVar n => SVar n
  | SAdd a b =>
      let a' := simplify a in
      let b' := simplify b in
      match a', b' with
      | SConst qa, SConst qb => SConst (qa + qb)
      | SConst qa, _ => if Qeq_bool qa 0 then b' else SAdd a' b'
      | _, SConst qb => if Qeq_bool qb 0 then a' else SAdd a' b'
      | _, _ => SAdd a' b'
      end
  | SMul a b =>
      let a' := simplify a in
      let b' := simplify b in
      match a', b' with
      | SConst qa, SConst qb => SConst (qa * qb)
      | SConst qa, _ =>
          if Qeq_bool qa 0 then SConst 0
          else if Qeq_bool qa 1 then b' else SMul a' b'
      | _, SConst qb =>
          if Qeq_bool qb 0 then SConst 0
          else if Qeq_bool qb 1 then a' else SMul a' b'
      | _, _ => SMul a' b'
      end
  | SPow a n =>
      let a' := simplify a in
      match n with
      | 0%nat => SConst 1
      | 1%nat => a'
      | _ => match a' with
             | SConst qa => SConst (Qpower qa (Z.of_nat n))
             | _ => SPow a' n
             end
      end
  end.

(* Exact derivative with respect to a variable (polynomial fragment). *)
Fixpoint sdiff (e : sexpr) (x : nat) : sexpr :=
  match e with
  | SConst _ => SConst 0
  | SVar n => SConst (if Nat.eq_dec n x then 1 else 0)
  | SAdd a b => SAdd (sdiff a x) (sdiff b x)
  | SMul a b => SAdd (SMul (sdiff a x) b) (SMul a (sdiff b x))
  | SPow a n =>
      SMul (SMul (SConst (inject_Z (Z.of_nat n))) (SPow a (n - 1)%nat)) (sdiff a x)
  end.

(* simplify preserves evaluation. *)
Theorem simplify_correct : forall (e : sexpr) (env : nat -> Q),
  seval (simplify e) env == seval e env.
Proof.
  induction e as [q | n | a IHa b IHb | a IHa b IHb | a IHa n]; intros env.
  - reflexivity.
  - reflexivity.
  - (* Add: 25 subgoals, row-major *)
    cbn [simplify].
    destruct (simplify a) as [qa | na | a1 a2 | m1 m2 | p1 pn] eqn:Ea;
    destruct (simplify b) as [qb | nb | b1 b2 | c1 c2 | d1 dn] eqn:Eb;
    cbn [seval] in IHa, IHb; specialize (IHa env); specialize (IHb env);
    cbn [seval].
    + setoid_rewrite IHa. setoid_rewrite IHb. reflexivity.
    + destruct (Qeq_bool qa 0) eqn:Qa; cbn [seval].
      * apply Qeq_bool_eq in Qa. setoid_rewrite Qa in IHa.
        setoid_rewrite <- IHa. setoid_rewrite IHb. ring.
      * setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + destruct (Qeq_bool qa 0) eqn:Qa; cbn [seval].
      * apply Qeq_bool_eq in Qa. setoid_rewrite Qa in IHa.
        setoid_rewrite <- IHa. setoid_rewrite IHb. ring.
      * setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + destruct (Qeq_bool qa 0) eqn:Qa; cbn [seval].
      * apply Qeq_bool_eq in Qa. setoid_rewrite Qa in IHa.
        setoid_rewrite <- IHa. setoid_rewrite IHb. ring.
      * setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + destruct (Qeq_bool qa 0) eqn:Qa; cbn [seval].
      * apply Qeq_bool_eq in Qa. setoid_rewrite Qa in IHa.
        setoid_rewrite <- IHa. setoid_rewrite IHb. ring.
      * setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + destruct (Qeq_bool qb 0) eqn:Qb; cbn [seval].
      * apply Qeq_bool_eq in Qb. setoid_rewrite Qb in IHb.
        setoid_rewrite <- IHb. setoid_rewrite IHa. ring.
      * setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + destruct (Qeq_bool qb 0) eqn:Qb; cbn [seval].
      * apply Qeq_bool_eq in Qb. setoid_rewrite Qb in IHb.
        setoid_rewrite <- IHb. setoid_rewrite IHa. ring.
      * setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + destruct (Qeq_bool qb 0) eqn:Qb; cbn [seval].
      * apply Qeq_bool_eq in Qb. setoid_rewrite Qb in IHb.
        setoid_rewrite <- IHb. setoid_rewrite IHa. ring.
      * setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + destruct (Qeq_bool qb 0) eqn:Qb; cbn [seval].
      * apply Qeq_bool_eq in Qb. setoid_rewrite Qb in IHb.
        setoid_rewrite <- IHb. setoid_rewrite IHa. ring.
      * setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + setoid_rewrite IHa. setoid_rewrite IHb. ring.
  - (* Mul *)
    cbn [simplify].
    destruct (simplify a) as [qa | na | a1 a2 | m1 m2 | p1 pn] eqn:Ea;
    destruct (simplify b) as [qb | nb | b1 b2 | c1 c2 | d1 dn] eqn:Eb;
    cbn [seval] in IHa, IHb; specialize (IHa env); specialize (IHb env);
    cbn [seval].
    + setoid_rewrite IHa. setoid_rewrite IHb. reflexivity.
    + destruct (Qeq_bool qa 0) eqn:Qa; cbn [seval].
      * apply Qeq_bool_eq in Qa. setoid_rewrite Qa in IHa.
        setoid_rewrite <- IHa. ring.
      * destruct (Qeq_bool qa 1) eqn:Qa1; cbn [seval].
        -- apply Qeq_bool_eq in Qa1. setoid_rewrite Qa1 in IHa.
           setoid_rewrite <- IHa. setoid_rewrite IHb. ring.
        -- setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + destruct (Qeq_bool qa 0) eqn:Qa; cbn [seval].
      * apply Qeq_bool_eq in Qa. setoid_rewrite Qa in IHa.
        setoid_rewrite <- IHa. ring.
      * destruct (Qeq_bool qa 1) eqn:Qa1; cbn [seval].
        -- apply Qeq_bool_eq in Qa1. setoid_rewrite Qa1 in IHa.
           setoid_rewrite <- IHa. setoid_rewrite IHb. ring.
        -- setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + destruct (Qeq_bool qa 0) eqn:Qa; cbn [seval].
      * apply Qeq_bool_eq in Qa. setoid_rewrite Qa in IHa.
        setoid_rewrite <- IHa. ring.
      * destruct (Qeq_bool qa 1) eqn:Qa1; cbn [seval].
        -- apply Qeq_bool_eq in Qa1. setoid_rewrite Qa1 in IHa.
           setoid_rewrite <- IHa. setoid_rewrite IHb. ring.
        -- setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + destruct (Qeq_bool qa 0) eqn:Qa; cbn [seval].
      * apply Qeq_bool_eq in Qa. setoid_rewrite Qa in IHa.
        setoid_rewrite <- IHa. ring.
      * destruct (Qeq_bool qa 1) eqn:Qa1; cbn [seval].
        -- apply Qeq_bool_eq in Qa1. setoid_rewrite Qa1 in IHa.
           setoid_rewrite <- IHa. setoid_rewrite IHb. ring.
        -- setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + destruct (Qeq_bool qb 0) eqn:Qb; cbn [seval].
      * apply Qeq_bool_eq in Qb. setoid_rewrite Qb in IHb.
        setoid_rewrite <- IHb. ring.
      * destruct (Qeq_bool qb 1) eqn:Qb1; cbn [seval].
        -- apply Qeq_bool_eq in Qb1. setoid_rewrite Qb1 in IHb.
           setoid_rewrite <- IHb. setoid_rewrite IHa. ring.
        -- setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + destruct (Qeq_bool qb 0) eqn:Qb; cbn [seval].
      * apply Qeq_bool_eq in Qb. setoid_rewrite Qb in IHb.
        setoid_rewrite <- IHb. ring.
      * destruct (Qeq_bool qb 1) eqn:Qb1; cbn [seval].
        -- apply Qeq_bool_eq in Qb1. setoid_rewrite Qb1 in IHb.
           setoid_rewrite <- IHb. setoid_rewrite IHa. ring.
        -- setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + destruct (Qeq_bool qb 0) eqn:Qb; cbn [seval].
      * apply Qeq_bool_eq in Qb. setoid_rewrite Qb in IHb.
        setoid_rewrite <- IHb. ring.
      * destruct (Qeq_bool qb 1) eqn:Qb1; cbn [seval].
        -- apply Qeq_bool_eq in Qb1. setoid_rewrite Qb1 in IHb.
           setoid_rewrite <- IHb. setoid_rewrite IHa. ring.
        -- setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + destruct (Qeq_bool qb 0) eqn:Qb; cbn [seval].
      * apply Qeq_bool_eq in Qb. setoid_rewrite Qb in IHb.
        setoid_rewrite <- IHb. ring.
      * destruct (Qeq_bool qb 1) eqn:Qb1; cbn [seval].
        -- apply Qeq_bool_eq in Qb1. setoid_rewrite Qb1 in IHb.
           setoid_rewrite <- IHb. setoid_rewrite IHa. ring.
        -- setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + setoid_rewrite IHa. setoid_rewrite IHb. ring.
    + setoid_rewrite IHa. setoid_rewrite IHb. ring.
  - (* Pow *)
    destruct n as [| [| n']]; cbn [simplify seval].
    + reflexivity.
    + exact (IHa env).
    + cbn [simplify].
      destruct (simplify a) as [qa | na | a1 a2 | m1 m2 | p1 pn] eqn:Ea;
      cbn [seval] in IHa; specialize (IHa env); cbn [seval].
      * setoid_rewrite IHa. reflexivity.
      * setoid_rewrite IHa. reflexivity.
      * setoid_rewrite IHa. reflexivity.
      * setoid_rewrite IHa. reflexivity.
      * setoid_rewrite IHa. reflexivity.
Qed.


(* Derivative power rule, as an evaluation equality:
   d/dx x^n at x = v is n * v^(n-1). *)
Theorem sdiff_pow : forall (x : nat) (n : nat) (v : Q),
  seval (sdiff (SPow (SVar x) n) x) (fun _ => v)
  == inject_Z (Z.of_nat n) * Qpower v (Z.of_nat (n - 1)%nat).
Proof.
  intros x n v. destruct n as [| n']; simpl.
  - (* n = 0: derivative of x^0 = 1 is 0 *)
    destruct (Nat.eq_dec x x) as [_ | C]; [ | contradiction ].
    simpl. ring.
  - (* n = S n' *)
    destruct (Nat.eq_dec x x) as [_ | C]; [ | contradiction ].
    simpl. ring.
Qed.

(* Derivative linearity, as an evaluation equality. *)
Theorem sdiff_add : forall (a b : sexpr) (x : nat) (env : nat -> Q),
  seval (sdiff (SAdd a b) x) env
  == seval (sdiff a x) env + seval (sdiff b x) env.
Proof. intros a b x env. reflexivity. Qed.

(* ---------- 2. Born rule (rational amplitudes) ---------- *)

(* A complex amplitude is a pair (re, im) of rationals. *)
Definition complex : Type := (Q * Q)%type.
Definition cnorm_sq (c : complex) : Q :=
  (fst c * fst c + snd c * snd c)%Q.
(* Keep cnorm_sq folded: simpl/cbn would beta-reduce it into fst/snd
   projections, which ring cannot handle as atoms. *)
Opaque cnorm_sq.

(* A qubit state is a pair of complex amplitudes (amp0, amp1). *)
Definition qubit : Type := (complex * complex)%type.
Definition born_p0 (q : qubit) : Q := cnorm_sq (fst q).
Definition born_p1 (q : qubit) : Q := cnorm_sq (snd q).
Definition qnorm_sq (q : qubit) : Q := (born_p0 q + born_p1 q)%Q.

(* Born-rule normalization: if the state is normalized, the Born
   probabilities sum to 1. *)
Theorem born_normalized : forall (q : qubit),
  qnorm_sq q == 1 -> (born_p0 q + born_p1 q == 1)%Q.
Proof. intros q H. exact H. Qed.

(* The X gate swaps the two amplitudes; it preserves the norm. *)
Definition gate_x (q : qubit) : qubit := (snd q, fst q).

Theorem gate_x_preserves_norm : forall (q : qubit),
  qnorm_sq (gate_x q) == qnorm_sq q.
Proof.
  intros q. destruct q as [[a0 a1] [b0 b1]].
  unfold qnorm_sq, gate_x, born_p0, born_p1. cbn [fst snd]. ring.
Qed.

(* A 2-qubit state is a 4-tuple of complex amplitudes
   (a00, a01, a10, a11). *)
Definition q2 : Type := (complex * complex * complex * complex)%type.
Definition q2_norm_sq (s : q2) : Q :=
  let '(a, b, c, d) := s in
  (cnorm_sq a + cnorm_sq b + cnorm_sq c + cnorm_sq d)%Q.

(* CNOT (control qubit 0, target qubit 1) swaps the |10> and |11>
   amplitudes; it preserves the total probability. *)
Definition gate_cnot (s : q2) : q2 :=
  let '(a, b, c, d) := s in (a, b, d, c).

Theorem gate_cnot_preserves_norm : forall (s : q2),
  q2_norm_sq (gate_cnot s) == q2_norm_sq s.
Proof.
  intros s. destruct s as [[[a b] c] d].
  unfold q2_norm_sq, gate_cnot. cbn [fst snd]. ring.
Qed.

(* ---------- 3. No-cloning (restricted, real amplitudes) ---------- *)

(* A real 2-qubit state is a 4-tuple of rationals (a00, a01, a10, a11). *)
Definition r2 : Type := (Q * Q * Q * Q)%type.

(* Scalar multiplication and addition on real 2-qubit states.
   Components are Qred-normalized so that rational arithmetic is
   Leibniz-equal (Qplus/Qmult do not normalize: 15/25 == 3/5 but
   15/25 <> 3/5 as Qmake, which would break plain = on r2). *)
Definition r2_scale (c : Q) (s : r2) : r2 :=
  let '(a, b, d, e) := s in
  (Qred (c * a), Qred (c * b), Qred (c * d), Qred (c * e))%Q.
Definition r2_add (s t : r2) : r2 :=
  let '(a, b, d, e) := s in
  let '(a', b', d', e') := t in
  (Qred (a + a'), Qred (b + b'), Qred (d + d'), Qred (e + e'))%Q.

(* A linear map is one that commutes with scaling and addition. *)
Definition linear (U : r2 -> r2) : Prop :=
  (forall (c : Q) (s : r2), U (r2_scale c s) = r2_scale c (U s)) /\
  (forall (s t : r2), U (r2_add s t) = r2_add (U s) (U t)).

(* Tensor product of a 1-qubit real state (a, b) with |0>. *)
Definition tensor0 (a b : Q) : r2 := (a, 0, b, 0)%Q.

(* Tensor product of two 1-qubit real states. *)
Definition tensor (a b c d : Q) : r2 := (a * c, a * d, b * c, b * d)%Q.

(* Second-component projection (r2 is left-nested ((Q*Q)*Q)*Q). *)
Definition r2_snd (s : r2) : Q := snd (fst (fst s)).

(* No linear map clones both |0> and the rational state
   (3/5)|0> + (4/5)|1>. Proof: linearity forces the |01> amplitude
   of U(psi tensor |0>) to be 0, while cloning forces it to 12/25. *)
Theorem no_cloning : forall (U : r2 -> r2),
  linear U ->
  U (tensor0 1 0) = tensor0 1 0 ->
  U (tensor0 0 1) = tensor0 0 1 ->
  U (tensor0 (3#5) (4#5)) = tensor (3#5) (4#5) (3#5) (4#5) ->
  False.
Proof.
  intros U [Hscale Hadd] H0 H1 Hclone.
  (* psi tensor |0> = (3/5)|00> + (4/5)|10>. *)
  assert (Hdecomp : tensor0 (3#5) (4#5)
                    = r2_add (r2_scale (3#5) (tensor0 1 0))
                             (r2_scale (4#5) (tensor0 0 1))).
  { unfold tensor0, r2_add, r2_scale. vm_compute. reflexivity. }
  (* By linearity, U(psi tensor |0>) = (3/5)|00> + (4/5)|10>. *)
  assert (Hlin : U (tensor0 (3#5) (4#5))
                  = r2_add (r2_scale (3#5) (tensor0 1 0))
                           (r2_scale (4#5) (tensor0 0 1))).
  { rewrite Hdecomp, Hadd, Hscale, Hscale, H0, H1. reflexivity. }
  (* But cloning says U(psi tensor |0>) = psi tensor psi. *)
  rewrite Hclone in Hlin.
  (* The |01> (second) component: linearity gives 0, cloning gives 12/25. *)
  assert (H2 : r2_add (r2_scale (3#5) (tensor0 1 0))
                       (r2_scale (4#5) (tensor0 0 1))
                = tensor (3#5) (4#5) (3#5) (4#5)) by (symmetry; exact Hlin).
  assert (Hcomp : r2_snd (r2_add (r2_scale (3#5) (tensor0 1 0))
                                  (r2_scale (4#5) (tensor0 0 1)))
                  = r2_snd (tensor (3#5) (4#5) (3#5) (4#5)))
    by (rewrite H2; reflexivity).
  unfold r2_snd, tensor0, r2_add, r2_scale, tensor in Hcomp.
  (* 0 = 12/25 is false in Q. *)
  vm_compute in Hcomp. discriminate Hcomp.
Qed.
