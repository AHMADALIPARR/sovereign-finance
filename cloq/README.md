# CLOQ v0.1 — q / Coq numerical solver

Status: source implementation, native runtime validation outstanding. No q or Coq binary was available in the authoring sandbox. No native proof receipt, runtime benchmark, or completed calibration is claimed.

## Pipeline

`request.ksb → q pivoted elimination → candidate.ksb → bytes-to-Coq → Cloq.v / Receipt.v → coqc + coqchk → admitted result`

`source/binary.k` is the unmodified user-supplied KSB+ layer 0 for ngn/k. The q port implements only the envelope, unsigned fields, CRC and binary64 operations needed for this solver, not all of KSB+. ngn/k and KX q are different runtimes. The q implementation uses native byte inspection (`0x0 vs`) and big-endian binary reading, not ngn/k's arithmetic packing. Signed zero is preserved on the wire; Coq maps either sign to exact integer zero. All nonfinite numbers are rejected by the solver protocol, although KSB+ itself can encode them.

## Requirements and entry points

- KX q (licensed installation), intended target 4.1 or newer; native version not verified.
- Coq 8.19 (intended target; `coqc`, `coqchk`); no external Coq packages.
- POSIX shell and GNU `realpath`, `od`, `awk`, `sed`, `sha256sum`, `make`.
- `Q_BIN`, `COQC`, `COQCHK` can point to installed binaries. There is no Python/BLAS/LAPACK runtime dependency.

```
make check
make demo
./tools/run.sh fixtures/linear.ksb build/solution.ksb
./tools/certify.sh fixtures/linear.ksb fixtures/linear_exact.ksb build/manual-proof
```

Create the parent directory for custom output paths. A successful run retains the proof sources, compiled objects, exact request and response bytes, and SHA-256 manifest in `build/solution.ksb.proof/`. Use a fresh output directory per run; existing artifacts are not invalidated by a failed rerun. Do not treat an old output as a fresh admission. Inspect the process exit code. `coqchk` must succeed before admission; no compilation error may be reclassified as ADMIT. Exit 2 indicates a preflight/usage failure; other nonzero exit codes may represent rejected evidence or infrastructure failures and require inspection. A failed proof build alone is not evidence of mathematical falsity.

## Wire protocol

All integers and FP64 words are big-endian. Envelope: magic KSB+ (4), version 1 (u16), header length 20 (u16), flags 0 (u16), reserved 0 (u16), payload size (u32), CRC-32/ISO-HDLC of payload (u32), payload. No trailing bytes. CRC is not authentication. Maximum KSB+ payload 16,777,216 bytes; solver restricts dimension to 1..32. The shell verifier also caps raw file size at 8,500 bytes to bound generated source size.

Request payload: ASCII `CLA1`, n:u32, n*n binary64 matrix entries in row-major order, n binary64 RHS entries. Response: ASCII `CLX1`, n:u32, n binary64 solution entries. No decimal round trips, user-supplied code, claimed residual, or claimed verdict in these payloads. The checker receives the original request separately, not a copy supplied by the solver.

## Mathematical acceptance

For a binary64 sign s, exponent e and fraction m, the exact scaled integer is Sx = (-1)^s*m if e=0, or (-1)^s*(2^52+m)*2^(e-1) for e in 1..2046, where S=2^1074. Decode e=2047 as invalid. Define M=S*A, v=S*b, y=S*x. The exact scaled residual is r=v*S-M*y. Let D=||M||∞||y||∞+||v||∞*S. Accept iff ||r||∞*2^40 <= D. Thus the intended normwise backward-error threshold is 2^-40 (about 9.095e-13); the zero-denominator convention accepts only a zero residual. Coq evaluates the inequality with arbitrary precision integers. It checks both CRCs, both message formats, dimensions, finite encodings and exact residual independently.

The intended theorem `check_sound` proves that a true checker result entails successful decoding and the exact integer inequality. This does NOT prove nonsingularity, a unique solution, forward accuracy, the IEEE rounding of every q operation, the mathematical equivalence of a particular norm implementation to an abstract norm theory, or correctness of the original ngn/k source. An ill-conditioned matrix can satisfy the backward bound while having a large forward error. The q solver refuses zero pivots. The Coq checker can admit a singular system with an accurate candidate: its contract is intentionally residual-only. Do not promote to a general solver correctness theorem. The threshold is fixed policy, not an empirically calibrated bound. The native startup checks test one, signed zero, smallest subnormal and a standard CRC vector, not all IEEE behavior.

## Implementation inventory

- `q/ksb.q`: canonical binary primitives, CRC, envelope and problem codec.
- `q/solver.q`: partial-pivot Gaussian elimination with back substitution; nonfinite intermediate checks.
- `q/main.q`: native binary preflight, request/response file driver.
- `coq/Cloq.v`: independent byte parser, CRC, exact binary64 decoding, residual checker, reflection theorem and edge examples.
- `tools/bytes-to-coq.sh`: data-only unsigned byte emission into a Coq list. No arbitrary source interpolation.
- `tools/certify.sh`: creates Receipt.v and requires kernel compilation and coqchk; optional persistent receipt.
- `tools/run.sh`: snapshots input, invokes q and verifier; only copies result after acceptance.
- `tests/check.sh`: 8 expected Coq verdicts, 3 native q success paths and singular rejection.
- `fixtures/`: independent precomputed wire-format fixtures (not q benchmark evidence).
- `source/binary.k`: original reference, unchanged.

## Open obligations

See PROOF-DEBT.md. No claim that this is a fully calibrated solver suite; v0.1 is the smallest end-to-end linear-system design. QR, SVD, nonlinear solvers, condition estimation, iterative refinement, ULP arithmetic bounds and comprehensive KSB+ parity remain future scope.
