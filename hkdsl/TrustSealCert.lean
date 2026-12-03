-- SPDX-License-Identifier: AGPL-3.0-only
-- Copyright (C) 2026 AHMADALIPARR
-- Transitive prime-seal closure (ADR-034, parent ADR-032).
-- Target: SnapKittyProofs.snapkitty_proofs_trust_seal, original statement
-- preserved. Original proof used native_decide; this file derives the seal
-- from verified lemmas: prime_seal_32_value (PrimeSeal32Cert.lean, zero
-- axioms) and the two length facts, each by kernel decide. No Mathlib
-- import: core Lean only. Compile with LEAN_PATH pointing at this
-- directory (for the PrimeSeal32Cert olean) under toolchain v4.34.0-rc1.
-- all_32_prime is not a conjunct of the seal statement, so it is not used
-- in the proof; it is already proved kernel-clean by decide in the
-- original file.

import PrimeSeal32Cert

namespace SnapKittyProofs

def theorem_pack : List String := [
  "T1:QLG_Six_Solutions",      -- HKDSL.qlg_six_complete
  "T2:SLA_Homomorphism",       -- HKDSL.sla_homomorphism
  "T3:QRA_Zero_Entropy",       -- HKDSL.qra_zero_entropy
  "T4:Tripartite_Isomorphism", -- HKDSL.tripartite_isomorphism
  "T5:JWT_Witness_Bounded",    -- HKDSL.jwt_bounded_lifetime
  "T6:Jordan_Contraction",     -- ParrPapers.fibonacci_banach_convergence
  "T7:Scaling_Arithmetic",     -- HKDSL.scaling_factor_arithmetic
  "T8:Prime_Seal_Arithmetic"   -- HKDSL.hkdsl_prime_seal_value
]

theorem theorem_pack_length : theorem_pack.length = 8 := by decide

theorem spine_32_length : all_32_primes.length = 32 := by decide

theorem snapkitty_proofs_trust_seal :
    prime_seal_32 = 525896479052627740771371797072411912900610967452630 ∧
    all_32_primes.length = 32 ∧
    theorem_pack.length = 8 :=
  ⟨prime_seal_32_value, spine_32_length, theorem_pack_length⟩

end SnapKittyProofs

#print axioms SnapKittyProofs.snapkitty_proofs_trust_seal
