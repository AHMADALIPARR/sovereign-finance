-- SPDX-License-Identifier: AGPL-3.0-only
-- Copyright (C) 2026 AHMADALIPARR
-- Kernel-checked prime seal (ADR-032, parent ADR-029).
-- Target: SnapKittyProofs.prime_seal_32_value, original statement preserved.
-- Original proof used native_decide (auxiliary axiom
-- SnapKittyProofs.prime_seal_32_value._native.native_decide.ax_1_1, MR-051).
-- This file proves the identical proposition by kernel decide: the kernel
-- evaluates the 32-factor product and the equality itself, so no auxiliary
-- axiom enters the proof term. No Mathlib import: core Lean only, so the
-- file compiles with bare `lean` under the pinned toolchain v4.34.0-rc1.
-- Fermat/Pocklington reuse: not applicable to this proposition — it is a
-- pure product identity; primality of the factors is the separate theorem
-- all_32_prime, already proved kernel-clean by decide in the original file.

namespace SnapKittyProofs

def all_32_primes : List Nat :=
  [2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37,
   41, 43, 47, 53, 59, 61, 67, 71, 73, 79, 83, 89, 97,
   101, 103, 107, 109, 113, 127, 131]

def prime_seal_32 : Nat := all_32_primes.foldl (· * ·) 1

theorem prime_seal_32_value :
    prime_seal_32 = 525896479052627740771371797072411912900610967452630 := by decide

end SnapKittyProofs

#print axioms SnapKittyProofs.prime_seal_32_value
