# CLOQ verification ledger

| ID | Obligation | Status |
|---|---|---|
| CL-001 | Original KSB+ source retained byte-for-byte | Verified by authoring comparison |
| CL-002 | Fixtures independently decoded, CRC and expected exact residual verdicts checked | Verified by authoring reference check; not native |
| CL-003 | q syntax, startup and solver native integration | UNRESOLVED — q unavailable |
| CL-004 | Coq source compilation and theorem kernel checking | UNRESOLVED — coqc/coqchk unavailable |
| CL-005 | Full KSB+ codec equivalence against ngn/k | UNRESOLVED — scope limited to needed subset |
| CL-006 | Abstract binary64 and matrix norm refinement proof | UNRESOLVED |
| CL-007 | Gaussian elimination correctness and forward-error/conditioning guarantees | UNRESOLVED |
| CL-008 | Complete FP64 rounding calibration and cross-platform repeatability | UNRESOLVED |
| CL-009 | Native negative-case checker tests | UNRESOLVED — test source supplied |
| CL-010 | End-to-end trust boundary including shell bridge and filesystem race resistance | UNRESOLVED — local trusted toolchain assumed |

No proof debt is closed by the text of a verdict. Runtime-independent authoring checks establish fixture properties only. No native Coq theorem is represented as already checked.
