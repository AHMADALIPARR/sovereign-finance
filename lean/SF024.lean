-- SF024.lean — T7 rational identity (SF-024).
-- SPDX-License-Identifier: AGPL-3.0-only
-- Copyright (C) 2026 AHMADALIPARR
--
-- Ahmad's handwritten T7 (HKDSL namespace, email 2026-11-29 21:33 PST):
--   scaling_factor_arithmetic : ((100000 : Rat) / 1024) = 97.65625
-- Core Lean v4.19.0 has no Rat type, so the Rat statement itself cannot be
-- stated here. Its exact content is the rational equality
-- 100000 / 1024 = 3125 / 32 = 97.65625, proved below in cross-multiplied
-- Nat form (the standard statement of rational equality without Rat).
-- The remainder 672 (proved correct in lean/HKDSL.lean, scaling_factor_alt)
-- is the fraction part: 672 / 1024 = 21 / 32 = 0.65625.
-- What this file does NOT do: state or prove anything about Rat, or claim
-- the Rat statement itself is proved. It proves the cross-multiplied
-- identities that carry the Rat statement's exact content.
-- All theorems: exit 0, zero errors, no unfinished proofs, standard axioms only.

theorem scaling_factor_rational_cross : 100000 * 32 = 1024 * 3125 := by decide

theorem scaling_factor_reduced : 3125 * 32 = 100000 := by decide

theorem scaling_factor_fraction_part : 672 * 32 = 21 * 1024 := by decide

#print axioms scaling_factor_rational_cross
#print axioms scaling_factor_reduced
#print axioms scaling_factor_fraction_part
