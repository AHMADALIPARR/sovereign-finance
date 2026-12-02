# Process history — tool invocation record available to this chat

Source: the runtime's process list, read 2026-12-01 ~21:48 PST. Each entry:
session id, OS pid, command (abridged only where the JSON payload is long;
the payloads are verifiable in ledger/UNIFIED-DEBT.jsonl itself), status,
exit code, duration. This is the available command record for this chat
(no ~/.bash_history file exists). 30 sessions. All commands ran locally on
this host; none targets a Codespace or any remote host.

- proc_05bdf260bc74, pid 35256 — `sed -n '135,300p' src/pmachine.hpp` (run-loop dump) — completed, exit 0, 118 ms.
- proc_099f00984015, pid 38305 — `ps aux | grep -E 'sse|hermetic|llama|liboqs|cmake|make|g\+\+|node|artifact'`; `ps aux | wc -l`; bash_history check — completed, exit 0, 101 ms.
- proc_17b731cf35b2, pid 36920 — `./build.sh` (post-fix regression 173/5 PASS) + negative re-run (68/68) + ALOAD/ASTORE probe post-fix (BadAddress) — completed, exit 0, 86102 ms.
- proc_196936bbe0d4, pid 36789 — `sed -n '43,110p' src/array.hpp`; PCore ALOAD/ASTORE grep — completed, exit 0, 122 ms.
- proc_19b4af607c06, pid 34094 — `cat src/rational.hpp`; grammar return-statement grep — completed, exit 0, 97 ms.
- proc_24645a0f915b, pid 22520 — `sha256sum fst/GarnakQEC.fst`; `wc -l`; `grep -c "QED0"`; fstar presence check; verify_chain/simple_hash grep — completed, exit 0, 194 ms.
- proc_2d878b49b9d1, pid 36029 — negative suite build + run (68 PASS, 0 FAIL) — completed, exit 0, 27587 ms.
- proc_39c884fb212a, pid 26225 — `ls -la enki-advisory*.json`; `curl -s -m 10 http://127.0.0.1:8080/health` — completed, exit 0, 548 ms.
- proc_3bef1046b10d, pid 24826 — construction-events regeneration + SHA256SUMS/SHA3-512SUMS regeneration — completed, exit 0, 3678 ms.
- proc_3e9a56218ec9, pid 21881 — `grep -n 'IMPL-FST-001' ledger/UNIFIED-DEBT.jsonl` — completed, exit 0, 78 ms.
- proc_43335b216087, pid 33382 — instrumented audit-copy build + selftest run; check-log counts (173 logged, 173 PASS, 0 FAIL); receipt byte-identical diff — completed, exit 0, 45217 ms.
- proc_4ec514d22859, pid 19842 — `./build.sh && ./hermetic run tests/fixtures/functions.hao` — completed, exit 0, 59021 ms.
- proc_585e796220c3, pid 34177 — recursion/missing-return grep; CodeGen region dump — completed, exit 0, 28 ms.
- proc_5cacddf4c950, pid 22715 — ENKI advisory retry: `curl -s -m 280 http://127.0.0.1:8080/v1/chat/completions ... -o enki-advisory-2.json && python3 -c <json print> || head -c 1200 enki-advisory-2.json` — FAILED, exit 1, 280285 ms (curl timeout; no output file). Note: the command text contained a `python3 -c` JSON-print fallback that never ran a Python workflow — curl failed first and the fallback `head` also failed (no file). Recorded as it ran.
- proc_65ff37acae75, pid 32675 — full `t.check` inventory grep (101 source lines) — completed, exit 0, 106 ms.
- proc_746733a64b86, pid 32568 — fixture dump; pmachine step-limit, transpose, SHA-256 vector, hw agreement greps — completed, exit 0, 256 ms.
- proc_77d95b53acc5, pid 27525 — ledger glued-line diagnosis (awk/od/tail) — completed, exit 0, 92 ms.
- proc_7a20c97570b2, pid 33210 — audit-copy setup (`cp -r src`); common.hpp instrumentation patch (perl); expect_error + grammar-guard greps — completed, exit 0, 280 ms.
- proc_81f947ff7127, pid 36613 — ALOAD/ASTORE probe build + run, pre-fix (ok=1, silent out-of-bounds) — completed, exit 0, 8898 ms.
- proc_9292df82d725, pid 21506 — `sha256sum fst/ImaginaryCodeGAN_QBase.fst`; `wc -l`; ledger edit removing IMPL-FST-001 then appending the CLOSED entry; grep verification — completed, exit 0, 186 ms.
- proc_a87f1e59eee2, pid 36874 — preserve originals (pmachine.hpp, hw.hpp to fracture/originals/) + sha256 comparison — completed, exit 0, 107 ms.
- proc_afe9d7ca598b, pid 26322 — `./build.sh` + record loop + events/SUMS regeneration — completed, exit 0, 48421 ms.
- proc_b0e8543b10bb, pid 32444 — line counts; `sha256sum -c`; theorem grep count (38); receipts/events/debt/fcd counts; jq validation — completed, exit 0, 622 ms.
- proc_ba7b048792c3, pid 34442 — Op/Fail enum dump; contradictory-receipt awk; construction-event file existence check — completed, exit 0, 3411 ms.
- proc_c6b166700ac5, pid 28057 — record ledger + events/SUMS regeneration + verification — completed, exit 0, 7471 ms.
- proc_cc35561dc5b6, pid 34307 — EVIDENCE.log structure; duplicate-file grep; self-reference grep; FCD heads; admit/axiom scan — completed, exit 0, 263 ms.
- proc_cd2ea4d820fb, pid 34902 — STO/LOD enum dump; contradictory-receipt check; event existence — completed, exit 0, 407 ms.
- proc_ce4b82986952, pid 32370 — fracture directory setup; workspace file inventory (56 files); manifest coverage — completed, exit 0, 291 ms.
- proc_e226211b41c7, pid 27362 — ENKI-ADVISORY ledger grep/count checks — completed, exit 0, 172 ms.
- proc_eb116ffc7780, pid 27959 — ledger jq validation (33 entries, 31 open, 2 closed) — completed, exit 0, 231 ms.

## Suspension-turn commands (not in the 21:48 list; they ran after it)

- Focused pgrep / listeners / llama health / full ps check (BLACK BOX §3) —
  completed, exit 0. Found no experiment process; llama-server not responding.
- Codespace reconciliation greps (zero references; no .git; no remote URLs) —
  completed, exit 0.
- BLACKBOX-001 ledger append; negative-suite re-run to
  blackbox/fracture/negative-tests-output.txt (68/68); ALOAD/ASTORE probe
  re-run to blackbox/fracture/aload-probe-after-fix.txt (BadAddress);
  ps snapshot to blackbox/records/ps-snapshot-freeze.txt; llama health check
  to blackbox/records/llama-health-freeze.txt (curl exit 7).
