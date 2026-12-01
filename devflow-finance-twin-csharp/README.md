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
