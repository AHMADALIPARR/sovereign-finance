# CARTO native REXX orchestration (lane C, Regina 3.9.5)

- `orchestrate.rexx` — workflow runner. Invokes actual downstream
  programs in order, captures exit code + stdout/stderr per step,
  verifies expected output, writes one receipt per executed step, and
  rewrites a resumable state file after every step.
- `receipt.rexx` — receipt capture (also standalone): responsible_agent,
  carto_revision `c5d9c1d`, binary sha256 (via `sha256sum`), command,
  runtime, input identity sha256, exit code, stdout/stderr paths,
  fabric before/after, governance result, accounting result, txn id,
  cpu/wall/memory (GNU `/usr/bin/time -v`, else `NOT_MEASURED`), and a
  sha256 digest over the receipt body.

Steps: `kernel` (original `rexx-glue-kernel.rexx`, untouched, actions
ROUTE_NOTICE / ROUTE_LEDGER / BUILD_PACKET preserved), `rust` (adapter
binary path arg), `prolog` (`swipl -q -s carto.pl -g GOAL -t halt`),
`cobol` (ledger binary, optional stdin file), `node` (governance
adapter), `sf` (SF Haskell bridge at
`<stage>/docs/computational-accounting/ledger/sf-bridge` when present,
else `NOT_EXECUTED`).

A downstream not supplied is recorded `NOT_EXECUTED`, never faked; a
supplied path that does not exist fails (exit 3). No perl/python
subprocess is started (such binaries are rejected). No authorization
is fabricated: governance/accounting values are parsed from downstream
stdout (`GOVERNANCE=` / `ACCOUNTING=`) or `NOT_REPORTED`; fabric
after is parsed from `FABRIC=` or the `--fabric-after` argument.

Restart recovery: re-run with `--resume` to skip DONE/NOT_EXECUTED
steps whose receipt still exists; FAILED/pending steps run again.
Without `--resume`/`--force`, an existing state file is refused
(exit 4).

```
regina orchestrate.rexx --case ID --action ROUTE_NOTICE --target T \
  --state state.tsv --outdir out --kernel PATH \
  [--rust BIN [--rust-args ...]] [--carto-pl PATH [--prolog-goal ...]] \
  [--cobol BIN [--cobol-input FILE]] \
  [--node-adapter PATH [--node-args ...]] [--sf-bridge PATH] \
  [--agent NAME] [--txn ID] [--expect-<step> SUBSTR] [--resume]
```
Exit: 0 no step failed, 2 usage, 3 supplied path missing,
4 state exists, 5 step failed.
