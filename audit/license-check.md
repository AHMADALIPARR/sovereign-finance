# License check — sovereign-finance

Checked before any push. Holder: AHMADALIPARR, 2026.

## Root LICENSE

- Present, 661 lines, full canonical AGPLv3 text.
- sha256 `8486a10c4393cee1c25392769ddd3b2d6c242d6ec7928e1414efff7dfb2f07ef`,
  byte-identical to the LICENSE in Reimann-Operator.

## Header counts (37 files total)

- Headed (SPDX-License-Identifier: AGPL-3.0-only + Copyright (C) 2026 AHMADALIPARR): 28
  - coq/*.v: 11, lean/*.lean: 6, haskell/*.hs: 5, k/money.k + k/ledger.k: 2,
    smt/*.smt2: 2, Makefile: 1, verify.sh: 1.
- Skipped: 8, with reasons:
  - `k/binary.k` — verbatim drop; editing would break the recorded hash
    (sha256 `fcdac80a97ecbf332c887f76690c91bc95df07a8a26bbf7a2af6c6f2bc71cee0`).
  - `audit/*.jsonl` (3) — JSON lines cannot take comments.
  - `lean-toolchain` — single line; a comment would break toolchain parsing.
  - `README.md`, `audit/inventory.md`, `audit/license-check.md` — markdown
    docs, not headed, matching the other repos' READMEs; README.md carries
    a License section stating AGPL-3.0-only.
- The LICENSE itself: 1 (the license text, not headed).
- Reconciliation: 28 + 8 + 1 = 37. No other-license claims remain:
  word-boundary scan for MIT/Apache/BSD/GPL/Parr/BSL/MPL/CC0 finds only
  AGPL-3.0-only mentions.

## Gap found and fixed in this check

- `smt/Solvency.smt2` and `smt/Exposure.smt2` had no header. Added the
  `;` SPDX + Copyright header to both. Re-verified after the fix:
  `./verify.sh` still PASS, exit 0 (headers are comments; Z3 output unchanged).

## Result

License check PASS. AGPLv3-only. No conflicting claim. No `.py` files.
No secrets found by scan.
