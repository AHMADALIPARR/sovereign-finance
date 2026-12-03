(* SPDX-License-Identifier: AGPL-3.0-only *)
(* Copyright (C) 2026 AHMADALIPARR *)
From Coq Require Import Lists.List Bool.Bool Strings.String.
Import ListNotations.

(* Finite Boolean satisfiability, NOT a bitvector SMT solver. *)
Module ExactPropSat.
Inductive formula : Type :=
| Atom : string -> formula
| Not : formula -> formula
| And : formula -> formula -> formula.

Definition env := list (string * bool).

Fixpoint lookup (x : string) (v : env) : bool :=
  match v with
  | [] => false
  | (y,b) :: rest => if String.eqb x y then b else lookup x rest
  end.

Fixpoint eval (v : env) (f : formula) : bool :=
  match f with
  | Atom x => lookup x v
  | Not p => negb (eval v p)
  | And p q => andb (eval v p) (eval v q)
  end.

Fixpoint variables (f : formula) : list string :=
  match f with
  | Atom x => [x]
  | Not p => variables p
  | And p q => List.app (variables p) (variables q)
  end.

Fixpoint valuations (xs : list string) : list env :=
  match xs with
  | [] => [[]]
  | x :: rest =>
      let vs := valuations rest in
      List.app (map (fun v => (x,false) :: v) vs)
               (map (fun v => (x,true) :: v) vs)
  end.

Definition sat (f : formula) : bool :=
  existsb (fun v => eval v f) (valuations (nodup string_dec (variables f))).

Theorem sat_sound : forall f, sat f = true -> exists v : env, eval v f = true.
Proof.
  intros f H. unfold sat in H.
  apply existsb_exists in H.
  destruct H as [v [_ Hv]]. exists v. exact Hv.
Qed.

(* Exact decision semantics over the finite enumeration. *)
Theorem sat_enumeration_iff : forall f,
  sat f = true <->
  exists v, In v (valuations (nodup string_dec (variables f))) /\ eval v f = true.
Proof.
  intro f. unfold sat. apply existsb_exists.
Qed.

(* The missing independent completeness obligation is coverage of all
   assignments on variables f. Do not promote this file into a general SMT
   checker or interpret string labels as signed bitvector comparisons. *)
End ExactPropSat.
