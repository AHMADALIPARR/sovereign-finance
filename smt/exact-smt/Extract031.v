(* SPDX-License-Identifier: AGPL-3.0-only *)
(* Copyright (C) 2026 AHMADALIPARR *)
(* Extraction driver for the ADR-031 solver.
   Extracts solve_constraint and its computational closure (check_bv,
   blast_constraint, all_envs, width_consistent, eval, to_env).
   All proofs are Prop and are erased. The extracted code uses only
   bool/nat/string/list — no Z in this path. *)
From Coq Require Import Extraction.
Require Import ExtrOcamlBasic.
Require Import ExtrOcamlString.
Require Import ExactSMT.

Extraction "exactsmt_solver.ml"
  solve_constraint
  check_bv
  width_consistent
  all_envs
  all_bits.
