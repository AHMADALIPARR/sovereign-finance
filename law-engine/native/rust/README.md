# CARTO Nemotron FSM — Rust adapter

CLI over the original `law-engine/carto/runtime/nemotron-fsm.rs`
(upstream c5d9c1d). No external dependencies, no copied or alternate
transition table: `fsm.rs` includes the upstream file verbatim and
`src/main.rs` calls `NemotronFabric::handle` directly.

Layout assumed (repo-relative):

```text
law-engine/
  carto/runtime/nemotron-fsm.rs        (original, unmodified)
  native/rust/
    Cargo.toml
    fsm.rs                             include!("../../carto/runtime/nemotron-fsm.rs")
    src/main.rs                        CLI + tests
```

`fsm.rs` sits one level above `src/` so that `../../carto/...`
resolves to `law-engine/carto/...`; from `src/main.rs` the same
target would need `../../../carto/...`.

Run:

```sh
printf '%s\n' \
  'AttachEngine nemotron_reasoner' \
  'AuditCase case-001' \
  'SummonKernel carto_kernel' \
  'SpawnMetaLawyer corporate_builder' \
  'SealReceipt receipt-001' \
  | cargo run --quiet
cargo test
```

Each line prints `before=<state> event=<name> arg=<arg> after=<state>`;
state is held in one `NemotronFabric` across all lines. A transition
rejected by `handle` exits 1; a malformed line or unknown event
exits 2.
