(* Port of crates/quantabeta-backtest/src/main.rs
   Coq has no executable entry point; the two lines main prints are kept as a value. *)
(* SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
   Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust. *)

From Coq Require Import String List.
From QuantaBeta Require Import QBStr.
Import ListNotations.
Open Scope string_scope.

Definition banner : list string :=
  [ "QuantaBeta v0.1.0 — Sovereign Deterministic Alpha Mining";
    "Run: cargo test --workspace to verify all invariants" ].
