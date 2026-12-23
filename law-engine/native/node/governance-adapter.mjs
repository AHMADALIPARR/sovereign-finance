#!/usr/bin/env node
// CLI adapter over the original CARTO runtime modules.
//
// This file sits at law-engine/native/node/governance-adapter.mjs, so
// ../../carto/runtime/... resolves to law-engine/carto/runtime/...
// (upstream c5d9c1d). No governance logic is reimplemented here: the
// decision comes from evaluateGovernance, deed generation from
// generateTrustDeed, and the seal/sexpr from SummonEnvelope.
//
// Usage:
//   node governance-adapter.mjs '<deed-json>' <action> [finding] [trust]
//   node governance-adapter.mjs --generate '<deed-params-json>' <action> [finding] [trust]
//   echo '{"deed":{...},"action":"audit_case"}' | node governance-adapter.mjs
//   echo '{"generate":{...},"action":"audit_case"}' | node governance-adapter.mjs
//
// deed-json is the shape evaluateGovernance reads:
//   {"authority":"active","powers":["audit_case"],"restrictions":["modify_deed"]}
// deed-params-json is the shape generateTrustDeed reads:
//   {"deedId":"deed-001","deedClass":"sovereign","trustee":"CARTO",
//    "beneficiary":"Principal","powers":["audit_case"],
//    "restrictions":["modify_deed"]}
//
// Output: one JSON object {allowed, reason, action, deed_seal, envelope}.
// Exit codes: 0 = evaluation ran (allowed may be true or false; the
// JSON carries the decision), 2 = malformed invocation/input.

import { evaluateGovernance } from '../../carto/runtime/governance-gate.mjs';
import { generateTrustDeed } from '../../carto/runtime/trust-deed-generator.mjs';
import { SummonEnvelope } from '../../carto/runtime/summon-envelope.mjs';

function fail(message) {
  console.error(`error: ${message}`);
  console.error(
    "usage: node governance-adapter.mjs [--generate] '<deed-json>' <action> [finding] [trust]"
  );
  process.exit(2);
}

function parseJson(text, what) {
  try {
    return JSON.parse(text);
  } catch (err) {
    fail(`${what} is not valid JSON: ${err.message}`);
  }
}

async function readStdin() {
  let data = '';
  for await (const chunk of process.stdin) data += chunk;
  return data.trim();
}

async function main() {
  const argv = process.argv.slice(2);
  let deed;
  let action;
  let finding;
  let trust;

  if (argv.length === 0) {
    const input = await readStdin();
    if (!input) fail('no arguments and empty stdin');
    const parsed = parseJson(input, 'stdin');
    action = parsed.action;
    finding = parsed.finding;
    trust = parsed.trust;
    if (parsed.generate !== undefined) {
      deed = generateTrustDeed(parsed.generate);
    } else {
      deed = parsed.deed;
    }
  } else {
    let rest = argv;
    let generate = false;
    if (rest[0] === '--generate') {
      generate = true;
      rest = rest.slice(1);
    }
    if (rest.length < 2 || rest.length > 4) {
      fail(`expected '<deed-json>' <action> [finding] [trust], got ${rest.length} argument(s)`);
    }
    const parsed = parseJson(rest[0], 'deed argument');
    deed = generate ? generateTrustDeed(parsed) : parsed;
    [, action, finding, trust] = rest;
  }

  if (!action || typeof action !== 'string') fail('action is required');

  const { allowed, reason } = evaluateGovernance({ deed, action, finding, trust });
  const envelope = new SummonEnvelope(
    'governance-check',
    [action, allowed ? 'allowed' : 'denied'],
    { from: 'CARTO', to: 'GOVERNANCE_GATE', type: 'governance-check' }
  );

  console.log(
    JSON.stringify({
      allowed,
      reason,
      action,
      deed_seal: deed?.seal ?? null,
      envelope: envelope.toJSON(),
    })
  );
}

await main();
