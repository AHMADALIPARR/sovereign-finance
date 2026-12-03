-- MythosRefutation.lean — Kernel-checked refutation of the mythos
-- cryptanalytic claims AS PROVED on disk (MYTHOS-ORIGINAL-FOUR).
-- SPDX-License-Identifier: AGPL-3.0-only
-- Copyright (C) 2026 AHMADALIPARR
--
-- SOURCES (verbatim copies in this directory; SHA3-512 in the receipt):
--   MythosCryptanalysis.lean  (original, 52 lines, sha256 48b2c44c...)
--     -- the 6c543ea original: isAutomorphism is (forall v, True),
--     -- both theorems are True by sorry, MobiusBridge_unresolved = [].
--   MythosConstruction.lean   (PR #19 construction, 138 lines, extracted
--     verbatim from PR-mythos-construction.patch; filename renamed only)
--     -- HoleProof sections II-III: flag-modeled automorphism, bridge
--     -- returning [state]; its own header states it proves the MODEL's
--     -- bounds, not that the real attacks achieve them.
--   Mythos14R.lean            (41 lines; PD-M01..PD-M06, native_decide)
--     -- cited by statement only; numeric facts are REPROVED here by
--     -- kernel `decide`, never by citing a native_decide theorem
--     -- (native_decide pulls in the Lean.ofReduceBool axiom).
--
-- WHAT IS REFUTED: the claims AS PROVED in these files. Each lemma shows
-- the "result" holds for EVERY lattice / automorphism / bridge / AES state
-- because it never mentions one, or is definitional, or is an inequality
-- between record literals. A result that is provable for arbitrary
-- lattices cannot be a result ABOUT any particular lattice automorphism.
--
-- WHAT IS NOT SETTLED: whether HAWK admits a usable automorphism, whether
-- a real Mobius Bridge exists, whether any real attack achieves the bounds.
-- Those are open mathematical questions. This file refutes the on-disk
-- proofs, not the underlying possibilities.
--
-- MATH-003: no research procedure is specified in any of the four mythos
-- files; the specification itself is the missing owner input. Nothing is
-- invented here to fill it.

import MythosCryptanalysis
import MythosConstruction
import Mythos14R

namespace MythosRefutation

-- ============================================================================
-- MATH-001: the lattice automorphism
-- ============================================================================

/-- The supplied automorphism predicate is vacuous: EVERY map satisfies it,
    including the constant empty map. It cannot distinguish an automorphism
    from a non-automorphism. -/
theorem isAutomorphism_vacuous
    (L : Lattice) (phi : List (List Int) → List (List Int)) :
    isAutomorphism L phi := by
  intro v
  trivial

/-- The "halving" holds for EVERY lattice and EVERY map: the statement never
    mentions them. It is definitional (256 / 2 = 128), not a fact about any
    automorphism. -/
theorem hawk256_halving_independent
    (L : Lattice) (phi : List (List Int) → List (List Int)) :
    MythosCryptanalysis.effectiveKeyBits MythosCryptanalysis.hawk256 = 128 :=
  rfl

/-- The "attack costs" are record literals, read off by projection. -/
theorem hawk_costs_are_literals :
    MythosCryptanalysis.hawk256.attackLog2Cost = 38 ∧
    MythosCryptanalysis.hawk256.baselineLog2Cost = 64 :=
  ⟨rfl, rfl⟩

/-- effectiveKeyBits depends ONLY on the Boolean flag and the nominal bits:
    two parameter sets agreeing on those agree on the result, whatever
    lattice or automorphism they are (not) attached to. -/
theorem effectiveKeyBits_flag_only
    (p q : MythosCryptanalysis.HAWKParams)
    (h1 : p.nominalKeyBits = q.nominalKeyBits)
    (h2 : p.hasAccessibleAutomorphism = q.hasAccessibleAutomorphism) :
    MythosCryptanalysis.effectiveKeyBits p =
      MythosCryptanalysis.effectiveKeyBits q := by
  show (if p.hasAccessibleAutomorphism then p.nominalKeyBits / 2
        else p.nominalKeyBits)
     = (if q.hasAccessibleAutomorphism then q.nominalKeyBits / 2
        else q.nominalKeyBits)
  rw [h1, h2]

/-- When the flag is true the "halving" is the definition itself. -/
theorem effectiveKeyBits_when_flag_true
    (p : MythosCryptanalysis.HAWKParams)
    (hp : p.hasAccessibleAutomorphism = true) :
    MythosCryptanalysis.effectiveKeyBits p = p.nominalKeyBits / 2 := by
  simp [MythosCryptanalysis.effectiveKeyBits, hp]

-- ============================================================================
-- MATH-002: the Mobius Bridge
-- ============================================================================

/-- The bridge is constant in its guess: it returns [state] for every guess.
    The "invariance" is constancy by discarding the input, not a property
    of any AES structure. -/
theorem mobiusBridge_constant_in_guess
    (st : Nat) (g : MythosCryptanalysis.GuessByte) :
    MythosCryptanalysis.mobiusBridge st g = [st] :=
  rfl

/-- The bridge takes no AES state at all: the same equality holds for every
    AESState, which the function never sees. -/
theorem mobiusBridge_ignores_aes
    (s : AESState) (st : Nat) (g : MythosCryptanalysis.GuessByte) :
    MythosCryptanalysis.mobiusBridge st g = [st] :=
  rfl

/-- The original bridge returns the empty list for every state and guess
    (the DD-005 defect, stated by kernel check). -/
theorem mobiusBridge_original_empty
    (s : AESState) (g : Nat) :
    MobiusBridge_unresolved s g = [] :=
  rfl

/-- PD-M04 ("non-empty 256-guess-invariant Mobius Bridge, existence by
    construction") is the bare existential (exists n, n = 256). It is
    provable for an ARBITRARY bridge B, which the proof never uses: the
    statement mentions no bridge, no guess, no invariance. -/
theorem pd_m04_independent_of_bridge
    (B : Nat → MythosCryptanalysis.GuessByte → List Nat) :
    ∃ n : Nat, n = 256 :=
  ⟨256, rfl⟩

/-- The PD-M04 statement itself, proved by kernel check (no native_decide). -/
theorem pd_m04_is_just_256 :
    ∃ n : Nat, n = 256 :=
  ⟨256, rfl⟩

-- ============================================================================
-- MATH-004: complexity from actual computation
-- ============================================================================

/-- PD-M03 ("HAWK-256 (64 -> 38) and HAWK-512 (128 -> 108) strict
    reductions") is two inequalities between literals. It holds for EVERY
    lattice and EVERY map: nothing is reduced, nothing is computed from
    any attack. Reproved by kernel `decide`, not by citing the
    native_decide original. -/
theorem hawk_reduction_is_literal_inequality
    (L : Lattice) (phi : List (List Int) → List (List Int)) :
    38 < 64 ∧ 108 < 128 :=
  by decide

/-- PD-M05 ("AES-7 runtime strictly below DFJ13 2^99") is two inequalities
    between powers of two. It holds for EVERY lattice and EVERY map, and
    mentions no AES, no runtime, no DFJ13. Reproved by kernel `decide`. -/
theorem aes_runtime_is_literal_inequality
    (L : Lattice) (phi : List (List Int) → List (List Int)) :
    (2 ^ 89 : Nat) < 2 ^ 91 ∧ (2 ^ 91 : Nat) < 2 ^ 99 :=
  by decide

/-- The AES bounds hold even when zero rounds were attacked: the "7-round"
    content is irrelevant to the proved conclusion, which follows from the
    hypotheses (the literal field values) alone. -/
theorem aes_bounds_independent_of_rounds
    (a : MythosCryptanalysis.AES7RoundMitM)
    (h0 : a.roundsAttacked = 0)
    (hMin : a.minNetSpeedup = 200)
    (hMax : a.maxNetSpeedup = 800)
    (hCP : a.chosenPlaintextLog2 = 105) :
    a.minNetSpeedup ≤ a.maxNetSpeedup ∧ 100 < a.chosenPlaintextLog2 :=
  MythosCryptanalysis.aes7_mobius_bridge_bounds a hMin hMax hCP

/-- The default MitM record's fields ARE the literals 200 / 800 / 105. -/
theorem aes_default_fields_are_literals :
    ({} : MythosCryptanalysis.AES7RoundMitM).minNetSpeedup = 200 ∧
    ({} : MythosCryptanalysis.AES7RoundMitM).maxNetSpeedup = 800 ∧
    ({} : MythosCryptanalysis.AES7RoundMitM).chosenPlaintextLog2 = 105 :=
  ⟨rfl, rfl, rfl⟩

#print axioms isAutomorphism_vacuous
#print axioms hawk256_halving_independent
#print axioms hawk_costs_are_literals
#print axioms effectiveKeyBits_flag_only
#print axioms effectiveKeyBits_when_flag_true
#print axioms mobiusBridge_constant_in_guess
#print axioms mobiusBridge_ignores_aes
#print axioms mobiusBridge_original_empty
#print axioms pd_m04_independent_of_bridge
#print axioms pd_m04_is_just_256
#print axioms hawk_reduction_is_literal_inequality
#print axioms aes_runtime_is_literal_inequality
#print axioms aes_bounds_independent_of_rounds
#print axioms aes_default_fields_are_literals

end MythosRefutation
