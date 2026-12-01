# Devflow Finance Twin (C#)

C# port of the finance-twin sources from `SNAPKITTYWEST/devflow-finance-twin`.
This tree is a .NET 8 class library, a console CLI/sandbox, and an xUnit test project.

## Build and test

Requires the .NET 8 SDK.

```bash
dotnet build -m:1
dotnet test -m:1
```

The GitHub Actions workflow in this repository runs those two commands against this folder.

## What is in the compiled library

### Finance twin core (ports of `src/*.py` and `products/bank_sandbox.py`)

- `FinanceTwinEngine` / `Money` / `RateLimiter` — `CREATE_ACCOUNT`, `POST_TRANSACTION`, `CREATE_INVOICE`, `RECORD_PAYMENT`, `CREATE_OBLIGATION`, `APPROVE_TRANSACTION`, `REJECT_TRANSACTION`, `REVERSE_TRANSACTION`. Money is quantized to 4 decimal places with `MidpointRounding.ToEven`. `MaxBalance` is `99999999999999999.9999`; `MaxTransactionAmount` is `99999999999999.9999`.
- `WormStorageEngine` — append-only JSONL SHA-256 prev-hash chain. Hash canonicalization uses compact sorted-key JSON; the written line uses default separators, matching the Python source.
- `CryptographicAuditLayer` — SHA-256 decision seals and chain verification.
- `QuantumAbstractionLayer` — SHA3-256 entropy, QAOA-style weight adjustment (`1 + (int(entropy[:4],16)/65535)*0.05`), random bytes, and hashing.
- `BankSandbox` — treasury/customer sample posted through the engine.
- CLI (`DevflowFinanceTwin.Cli`) — `CREATE_ACCOUNT`, `POST_TRANSACTION`, `CREATE_INVOICE`, `VERIFY_HISTORY`, `STATUS`, `SANDBOX`.

### WebAssembly ports (`wasm/*.wat`)

- `AccountRegistry`, `LedgerReplay` (XOR checksum, seed `0x534F5652`, 32-byte stride), `Isa`, `Sha256CompressWat` (the simplified single-round compression from `sha256.wat`, not a full SHA-256).
- `RuntimeWat` — exported `validate_quantum_output`, `validate_quantum_batch`, `mix_quantum_entropy`, `malbolge_entropy_step`, `shrewd_generate_orders`, `twin_simulate_execution`, `check_leverage`, `check_risk_budget`, `amm_swap`, `borrowchain_commit_fill`, `bifrost_handshake`, `bifrost_sync_twin`, `firmware_flash_bios`, `engine_tick`, `initialize`.
- `WormFrameWat` — `serialize_worm_frame`, `compute_fast_merkle_root` (seed `0x534F56524549474E`, rotate-left 13 XOR fold), `clear_borrowchain_log`.

### NAND ports

- `NandVm` from `he-binary-functor/nand-architecture/rust/src/lib.rs`.
- `NandDag` from `gfnand/src/nand_lowering.rs`.

### Sovereign ledger (port of `sovereign/ledger/*.go`)

`LedgerEngine` with hash-chained events, Merkle tree proofs, seal/verify/replay/export, JSON serialization, and file/stream I/O helpers. Event hashes use compact JSON of the canonical field set, matching `encoding/json.Marshal` field order. The Go `gob` format is not reproduced wire-for-wire; `FormatGob` in this port still emits JSON and is only a C# round-trip.

### Finance language ports (`finance/`)

- COBOL: `Ledgwycb` (128-byte request/response; missing company returns `BADREQ`; otherwise simulated success and ledger seq `000001234`), `LedgerPost` (indexed post/add on existing key), `WormBridge`, `Achrtrn` (ACH return eligibility, NACHA reason table, `SETTLED`/`POSTED` → `RETURNED`).
- PL/I: treasury record layouts and the `TreasuryProgram` pipeline, including the `HASH_BLOCK` placeholder (`ACC * 31 + 17` mod `2147483647`, concatenated HEX padded to 64 characters).
- RPGLE: `JsonExtractField` (as written, a successful extract copies the field name, not the JSON value), `EodDriver`, `LedrevSrv` / `LedgwyRpg` (reversal eligibility, DR/CR flip, idempotent `ALREADYREV`).
- Scala: `TreasuryPipeline` / `WormStore` / `Serializer` / `Crypto` (SHA-256 chain, 128-byte big-endian entries, 4096-byte payload) and a Task-style port of the ZIO pipeline. `WormStore.LastHash` always returns 64 zeros, as in the Scala source. `BuildSettings` records the `build.sbt` name, version, Scala 3.3.1, and ZIO 2.1.1 coordinates.

### Excluded original C# (not compiled)

`excluded/finance-csharp/LedgerGateway.cs` and `RtpRailAdapter.cs` are byte-for-byte copies of `finance/csharp/` in the source repo. They are not in any `.csproj`. `RtpRailAdapter.cs` references types that do not exist in the source tree (`IPaymentRailAdapter`, `ICobolGateway`, `RailSubmissionRequest`, `SubmissionResult`, `SubmissionAck`, `RailNotification`, `LedgerCommandRecord`, `CobolGateway`, `IbmInvoker`). Those types were not invented here.

## Tests

xUnit ports of `tests/test_stack.py` (91 cases) and `sovereign/ledger/ledger_test.go` / `example_test.go`, plus tests of the ACH/reversal/WAT/Scala/JSON-extract behavior described in those sources.

## CLI

```bash
dotnet run --project src/DevflowFinanceTwin.Cli -- STATUS --storage ledger.worm
dotnet run --project src/DevflowFinanceTwin.Cli -- SANDBOX
```

## Connected pipeline

`DevflowFinanceTwin.Integration.SystemPipeline` runs every command through the ported components in one pass:

| Step | Component |
|------|-----------|
| Command, decimal money, decision seal | `FinanceTwinEngine` |
| Append-only SHA-256 record chain | `WormStorageEngine` |
| Seal chain check | `CryptographicAuditLayer.ChainVerify` |
| i64 balances (1 unit = 0.0001) | `Wasm.AccountRegistry` |
| New balances computed on NAND gates and checked against the registry | `NandAlu` over `NandDag` (add, sub) and `NandVm` (9-NAND full adder) |
| D and C record per transfer | COBOL `LedgerPost` |
| Ledger records; reversals flip D/C | RPGLE `LedrevSrv` |
| SHA-256 `WormBlock` chain per transfer | Scala `TreasuryPipeline` |
| Block hash chain per transfer | PL/I `TreasuryProgram.HashBlock` |
| One hash-chained event per command, linked to the WORM record hash | `Sovereign.Ledger.LedgerEngine` |
| Op-code checksum over the WORM operations | `Wasm.LedgerReplay` |

`Verify()` re-checks every chain and the invariants that sovereign-finance states in Lean and Coq:

- `lean/Transfer.lean`, `coq/LedgerConservation.v`: a transfer conserves the total and never overdraws.
- `coq/DoubleEntry.v`: every journal transaction sums to zero, and so does the whole journal.
- `coq/Settlement.v`: a batch of settlements conserves the total. The test reproduces `qsettle_batch_example` ((3, 5), settle [1; 2] gives (0, 8)) and `qsettle_batch_not_always_zero`.
- `k/holographic.k`: any sub-ledger of balanced transactions sums to zero.

```bash
dotnet run --project src/DevflowFinanceTwin.Cli -- PIPELINE --dir pipeline-run
```

## Benchmarks

BenchmarkDotNet 0.14.0, `bench/DevflowFinanceTwin.Bench`. Measured 2026-11-30 on Intel Xeon Processor (8 cores, 2.4 GHz), Debian 13, .NET SDK 8.0.428, runtime .NET 8.0.34, X64 RyuJIT AVX-512. Job: 1 launch, 3 warmup, 10 iterations. Times are per operation.

| Benchmark | Mean | Error | StdDev | Allocated |
|-----------|-----:|------:|-------:|----------:|
| `TwinPostTransaction` (200 posts per fresh WORM file) | 1.259 ms | 0.544 ms | 0.360 ms | 236.08 KB |
| `PipelineTransfer` (200 transfers, all components) | 1.376 ms | 0.674 ms | 0.401 ms | 274.09 KB |
| `WormAppend` (200 appends per fresh file) | 251.155 μs | 18.192 μs | 10.826 μs | 81.61 KB |
| `WormVerifyIntegrity` (1,000-record chain, per record) | 3.514 μs | 0.189 μs | 0.113 μs | 4.98 KB |
| `AuditSealChainVerify` (1,000 seals, per seal) | 4.639 μs | 0.110 μs | 0.065 μs | 7.87 KB |
| `SovereignHashChainVerify` (1,000 events, per event) | 2.054 μs | 0.598 μs | 0.356 μs | 3.4 KB |
| `LedgerReplayVerify` (10,000 events, per event) | 0.5213 ns | 0.0095 ns | 0.0063 ns | - |
| `AccountRegistryPost` (64 accounts) | 53.5827 ns | 1.4267 ns | 0.9437 ns | - |

64-bit add, NAND against native:

| Benchmark | Mean | Error | StdDev | Ratio |
|-----------|-----:|------:|-------:|------:|
| `NativeAdd` | 0.5150 ns | 0.0016 ns | 0.0008 ns | 1.00 |
| `NandDagAdd` | 2,343.2481 ns | 57.9307 ns | 38.3176 ns | 4,549.89 |
| `NandDagSub` | 3,277.2769 ns | 1,456.3510 ns | 866.6511 ns | 6,363.49 |
| `NandVmAdd` | 10,787.1567 ns | 179.0902 ns | 106.5737 ns | 20,945.43 |

```bash
dotnet run -c Release --project bench/DevflowFinanceTwin.Bench -- --filter '*'
```

CI builds the benchmark project and runs it once with `--job Dry`.
