(* SPDX-License-Identifier: AGPL-3.0-only *)
(* Copyright (C) 2026 AHMADALIPARR *)
(* Extraction driver for ExactPropSat.
   Extracts the computational content (eval, sat, valuations, variables, lookup)
   to OCaml. Proofs (sat_sound, sat_enumeration_iff) are Prop and are erased. *)
From Coq Require Import Extraction.
Require Import ExtrOcamlBasic.
Require Import ExtrOcamlString.
Require Import ExactPropSat.

Extraction "exactpropsat.ml"
  ExactPropSat.eval
  ExactPropSat.sat
  ExactPropSat.valuations
  ExactPropSat.variables
  ExactPropSat.lookup.
