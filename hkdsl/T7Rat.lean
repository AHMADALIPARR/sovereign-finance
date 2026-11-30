-- SPDX-License-Identifier: AGPL-3.0-only
-- Copyright (C) 2026 AHMADALIPARR
-- T7 rational identity (SF-024). The supplied T7 Rat form
-- (100000 : Rat) / 1024 = 97.65625 was unstatable in core Lean
-- v4.19.0 (no Rat type in that toolchain); the Nat content was
-- carried by scaling_factor_alt in lean/HKDSL.lean (SF-023).
-- With the proper Mathlib, Rat is available and the identity is
-- proved directly. Verified: lean exit 0, zero sorry.
-- Mathlib: leanprover/lean4:v4.34.0-rc1 (Reimann-Operator lean-checked).
import Mathlib.Data.Rat.Cast.Order
import Mathlib.Tactic.NormNum

namespace HKDSL

/-- T7 rational identity: 100000 / 1024 = 97.65625 over Rat. -/
theorem scaling_factor_rat : (100000 : ℚ) / 1024 = 97.65625 := by norm_num

end HKDSL
