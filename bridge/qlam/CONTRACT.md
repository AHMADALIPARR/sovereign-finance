# QLAM -> Sovereign Finance bridge contract v1

Agents: Agent1 = Sovereign Finance arithmetic authority.
Agent2 = QLAM execution (CARTO/TRITON/COBOL/Archivum).
Neither agent certifies the other's execution.

## Shared pin

- Sovereign Finance base: a8e17a3340023dc9fcccf8d8a196068acf43d390
- QLAM PR184 head at contract time: 4f55b2324ec1b90cb1b2a7450ee9cbbcf69ebb95
- Bridge protocol: QLAM-BRIDGE 1 (explicit negotiation, mismatch exit 2)

## Wire format

First directive: `QLAM-BRIDGE 1`. Then `tx` blocks of
`UNIT ACCOUNT NUM DEN`, `carto STATE EVENT`,
`triton NUM DEN NUM DEN` (scalar, vector),
`cobol ACCOUNT NUM DEN NUM DEN` (debit, credit),
`obligation settled|outstanding NAME...`.

## Arithmetic

Exact Rational only (NUM % DEN, DEN != 0). No float, no SQL REAL,
no silent rounding. Single-unit transactions, balanced sum = 0,
TRITON scalar = vector, COBOL debit = credit, else exit 1.

## Records

Execution records persist in the COBOL COPYBOOK workspace
(ACCOUNT/AUTHORIZATION/CLAIM/EXAMINATION-FINDING/EXECUTION-CREDIT/
NOTICE/POSTING/RECEIPT-RECORD/TRANSACTION). Copybook records are
not proof of execution; exit codes below are.

## ELF / exits (observed)

- qlam-bridge: ghc build exit 0; tests 9/9, TESTS_EXIT=0
  (ok=0, version-mismatch=2, version-missing=2, version-malformed=2,
  unbalanced=1, triton-mismatch=1, cobol-mismatch=1, cross-unit=1,
  zero-denominator=1)
- ELF register (QLAM side): 283 files, 1305411712 bytes,
  2610823424 hex digits = 2*bytes, 281 distinct sha256
- COBOL workspace: cobc exit 0, regina exit 0, cursor recovery 2->3,
  duplicate credit rejected, overflow rejected, total 1079 = 946+133
- Octave register check: exit 0, hex_eq_2bytes=1

## Hold

QLAM PR183/PR184 merge=0. This PR merge=0. JJ merges.
