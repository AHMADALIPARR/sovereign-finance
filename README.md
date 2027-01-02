# sovereign-finance

| Ref / ID | Domain | Artifact Path | Compiler / Gate | Verification | Status |
|---|---|---|---|---|---|
| `SF-MATH-01` | Custom Math | `coq/` | Coq | Path exists at main 2cc5633e | `ACTIVE` |
| `SF-MATH-02` | Custom Math | `lean/` | Lean 4 | Path exists at main 2cc5633e | `ACTIVE` |
| `SF-MATH-03` | Custom Math | `math/fermat/FermatFactorization.v` | Coq | Filename search total=0 | `MISSING` |
| `SF-HKDSL-01` | DSL | `hkdsl/` | Lean 4 / Coq | Path exists at main 2cc5633e | `ACTIVE` |
| `SF-GATE-01` | L0 Gate | `l0_gate.pl` | Perl | In PR #45 branch, not on main | `PENDING` |
| `SF-COBOL-01` | Ledger / ACH / Treasury | `cobol/` | COBOL | Path exists at main 2cc5633e | `ACTIVE` |
| `SF-TREASURY-01` | Treasury | `treasury/zk/` | - | Path exists at main 2cc5633e | `ACTIVE` |
| `SF-BRIDGE-01` | Bridge | `bridge/qlam/` | Haskell | Path exists at main 2cc5633e | `ACTIVE` |
| `SF-LAW-01` | Law Engine | `law-engine/` | COBOL / REXX / Perl | Path exists at main 2cc5633e | `ACTIVE` |
| `SF-SBOM-01` | Release | `sovereign-bom/SBOM.spdx.json` | SPDX | Path exists at main 2cc5633e | `ACTIVE` |
| `SF-SBOM-02` | Release | `sovereign-bom/SBOM.cyclonedx.xml` | CycloneDX | Path exists at main 2cc5633e | `ACTIVE` |
| `SF-SBOM-03` | Release | `sovereign-bom/CBOM.cyclonedx.json` | CycloneDX | Path exists at main 2cc5633e | `ACTIVE` |
| `SF-SBOM-04` | Release | `sbom.cdx.json` | CycloneDX | Not on main; generator script not received | `MISSING` |
| `SF-DOCS-01` | Documentation | `docs/REFERENCE.md` | - | Path exists at main 2cc5633e | `ACTIVE` |
| `SF-DOCS-02` | Documentation | `docs/README-ledger-prior.md` | - | Prior root README preserved in this change | `ACTIVE` |

## Top-level layout at main `2cc5633e`

`git ls-files | cut -d/ -f1 | sort -u` equivalent from live root listing: 49 entries.

- `.github`
- `LICENSE`
- `Makefile`
- `README.md`
- `assertica`
- `audit`
- `bridge`
- `c`
- `church-chapel`
- `cloq-pipeline.svg`
- `cloq`
- `cobol`
- `compound-growth.svg`
- `coq`
- `devflow-finance-twin-csharp`
- `docs`
- `dqt`
- `drill-002-debt.svg`
- `dylan-apple-workshop`
- `entropy.svg`
- `flt-rope`
- `haskell`
- `hee`
- `hermetic-array`
- `hermetic-crystallization-architecture.svg`
- `hermetic-crystallization`
- `hkdsl`
- `imports`
- `k`
- `law-engine`
- `lean-toolchain`
- `lean`
- `mythos-c`
- `mythos-compiler`
- `mythos-lean`
- `portfolio-variance.svg`
- `pq`
- `prolog`
- `qc-debt-compiler`
- `quantabeta-core-port`
- `rational-operations.svg`
- `research`
- `smt`
- `sovereign-bom`
- `treasury`
- `vanishing-calculator`
- `verify.sh`
- `voxel`

Proposed domain layout `math/ compiler/ gates/ hkdsl/ docs/` is not the current layout. No tree move in this change.
