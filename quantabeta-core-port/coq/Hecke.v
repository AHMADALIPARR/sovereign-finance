(* Port of crates/ramanujan-ops/src/hecke.rs
   Hecke operators T_n on q-expansions. Exact Z coefficients. *)
(* SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
   Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust. *)

From Coq Require Import ZArith List Lia.
Import ListNotations.
Open Scope Z_scope.

Record ModularForm := { level : Z; weight : Z; coeffs : list Z }.
Definition prec (f : ModularForm) : nat := length (coeffs f).

Record HeckeOperator := { index : Z; op_weight : Z }.

(* divisors in the source's order: i, n/i for i = 1.. while i*i <= n *)
Fixpoint divisors_aux (fuel : nat) (i n : Z) : list Z :=
  match fuel with
  | O => []
  | S f =>
    if Z.ltb n (i * i) then []
    else if Z.eqb (n mod i) 0 then
      (if Z.eqb i (n / i) then [i] else [i; n / i]) ++ divisors_aux f (i + 1) n
    else divisors_aux f (i + 1) n
  end.

Definition divisors (n : Z) : list Z := divisors_aux (S (Z.to_nat n)) 1 n.

(* T_n(f) has a_m = sum_{d | gcd(n,m)} d^(k-1) * a_{nm/d^2}; None where the source
   panics (k = 0, u32 underflow) *)
Definition apply (op : HeckeOperator) (f : ModularForm) (pr : nat) : option ModularForm :=
  let n := index op in
  let k := op_weight op in
  if Z.eqb k 0 then None
  else Some {| level := level f; weight := weight f;
               coeffs := List.map (fun m =>
                 let mz := Z.of_nat m in
                 fold_left (fun coeff d =>
                   let idx := (n * mz) / (d * d) in
                   if Z.ltb idx (Z.of_nat (prec f)) then coeff + d ^ (k - 1) * nth (Z.to_nat idx) (coeffs f) 0
                   else coeff) (divisors (Z.gcd n mz)) 0) (seq 0 pr) |}.

(* Deligne bound check: |a_p| <= 2 * p^((k-1)/2); None where the source panics *)
Definition deligne_bound_holds (a_p p k : Z) : option bool :=
  if Z.eqb k 0 then None else Some (Z.leb (Z.abs a_p) (2 * p ^ ((k - 1) / 2))).

(* T_1 is the identity operator on every coefficient that exists. *)
Theorem hecke_t1_identity : forall k f pr m,
  0 < k -> (m < pr)%nat -> (m < prec f)%nat ->
  exists g, apply {| index := 1; op_weight := k |} f pr = Some g /\
            nth m (coeffs g) 0 = nth m (coeffs f) 0.
Proof.
  intros k f pr m Hk Hm Hp.
  unfold apply. cbn [index op_weight]. destruct (Z.eqb_spec k 0) as [E | _]; [lia |].
  eexists. split; [reflexivity |]. cbn [coeffs].
  erewrite nth_indep by (rewrite length_map, length_seq; exact Hm).
  rewrite map_nth. rewrite seq_nth by exact Hm. cbv beta. rewrite Nat.add_0_l.
  rewrite Z.gcd_1_l, Z.mul_1_l.
  replace (divisors 1) with [1] by reflexivity.
  cbn [fold_left]. rewrite Z.mul_1_l, Z.div_1_r.
  destruct (Z.ltb_spec (Z.of_nat m) (Z.of_nat (prec f))) as [_ | C]; [| lia].
  rewrite Z.pow_1_l by lia.
  rewrite Nat2Z.id. lia.
  Unshelve. exact 0%nat.
Qed.
