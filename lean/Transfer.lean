-- Transfer.lean — transfer conservation and no-overdraft over Int.
-- SPDX-License-Identifier: AGPL-3.0-only
-- Copyright (C) 2026 AHMADALIPARR
-- Core Lean only (no Mathlib). The Q version is Coq (QArith).

def transfer (a b x : Int) : Int × Int := (a - x, b + x)

theorem transfer_conservation (a b x : Int) :
    (transfer a b x).1 + (transfer a b x).2 = a + b := by
  simp [transfer]
  omega

theorem transfer_no_overdraft (a b x : Int) :
    0 ≤ x → x ≤ a → 0 ≤ (transfer a b x).1 := by
  intro h0 h1
  simp [transfer]
  omega
