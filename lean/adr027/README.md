# ADR-027 local integration candidate

The mounted baseline `HawkAutoOracle.lean` is 3,668 bytes, SHA-256
`05b170c24ea0e96132cd02751fac05e770a4c80410a64c9221493f88b6a2c6d8`.
It is copied unchanged. The reported newer 15,628-byte source, original
Math003Procedure.lean, and l0_gate.pl were not available in this runtime.

1. Math003Procedure.lean: generic witness/checker/domain and fuel-bounded
   selection, with proposed soundness, domain membership and budget
   monotonicity proofs using explicit rewrites. No equivalence to the original
   procedure or transitive axiom inventory has been established.
2. HawkGalois.lean: connects the mounted matrix certificate checker to the
   generic procedure using a computed domain of inverse exponents modulo 2n.
   The budget counts checks, not domain construction. The domain is not all
   lattice isometries. Gram validity is checked, not inferred from substitution.
3. HawkGaloisRing.lean: exact four-coordinate negacyclic multiplication and
   X -> X^3 algebraic proofs for arbitrary integer coefficients in rank four.
   This companion uses Mathlib's ring tactic; the first three files use Std.
   General quotient-algebra correspondence, positive definiteness of arbitrary
   input Gram forms, and correspondence to a HAWK instance are not established.
   Multiplication by two is a linear map, not a ring endomorphism.

Local independent Perl arithmetic checks: 35 passed. These are not Lean
checks. The local runner returned 1 when Lean was absent. No gate invocation,
no axiom output, no remote access, no original-source replacement. To attempt
compilation in a prepared Lean/Mathlib environment, run `perl verify_local.pl`
with `LEAN_BIN` (if needed) and `L0_GATE` set to the original checker path.
Its final status deliberately remains 1 pending original interface and axiom
review. Do not treat it as a replacement for the original gate.
