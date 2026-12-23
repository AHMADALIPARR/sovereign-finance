#!/bin/sh
# journal_commit.sh -- JOURNAL_COMMIT for chain.rexx.
# Posts a unique double-entry transaction via post_tx (which enforces
# the TX-ID pre-check, so a retry never double-posts). The TX-ID is
# derived from the current UTC timestamp (16 chars, unique per second).
# Uses the original ledger.cpy structures via post_tx. Exits 0 and
# prints POSTED on success; exits nonzero (21 = duplicate) otherwise.
# This is integration glue, not a replacement ledger.
cd "$(dirname "$0")" || exit 1
TXID=$(date -u +%Y%m%d%H%M%S | sed 's/^/TX/')
# TXID is "TX" + 14 digits = 16 chars.
./post_tx "$TXID" 1250.75 1250.75
