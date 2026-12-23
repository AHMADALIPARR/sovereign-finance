# CARTO governance gate — Node adapter

CLI over the original CARTO runtime modules (upstream c5d9c1d),
imported, not reimplemented:

- `../../carto/runtime/governance-gate.mjs` — `evaluateGovernance`
- `../../carto/runtime/trust-deed-generator.mjs` — `generateTrustDeed`
- `../../carto/runtime/summon-envelope.mjs` — `SummonEnvelope`

Layout assumed (repo-relative):

```text
law-engine/
  carto/runtime/{governance-gate,trust-deed-generator,summon-envelope}.mjs
  native/node/governance-adapter.mjs
```

Run (Node 24):

```sh
# deed JSON + action -> {allowed, reason, ...}
node governance-adapter.mjs \
  '{"authority":"active","powers":["audit_case"],"restrictions":["modify_deed"]}' \
  audit_case

# generate the deed with the original generator, then evaluate
node governance-adapter.mjs --generate \
  '{"deedId":"deed-001","deedClass":"sovereign","trustee":"CARTO","beneficiary":"Principal","powers":["audit_case"],"restrictions":["modify_deed"]}' \
  audit_case

# or JSON on stdin: {"deed":{...},"action":"audit_case"}
#                   {"generate":{...},"action":"audit_case"}
```

Optional trailing `[finding] [trust]` are passed through to
`evaluateGovernance` (its defaults are `confirmed` / `high_trust`).
Output is one JSON object `{allowed, reason, action, deed_seal,
envelope}`. Exit 0 means the evaluation ran (read `allowed` for the
decision); exit 2 is a malformed invocation or input.
