#!/bin/sh
# SPDX-License-Identifier: AGPL-3.0-only
set -u
ghc -O1 -Wall -ihaskell bridge/qlam/Main.hs -o /tmp/qlam-bridge || exit 1
fail=0
check() { # name expected_exit input
  printf '%s\n' "$3" | /tmp/qlam-bridge - > /tmp/qb.out 2>/tmp/qb.err; rc=$?
  echo "$1 exit=$rc expected=$2 $(head -1 /tmp/qb.out) $(head -1 /tmp/qb.err)"
  [ "$rc" = "$2" ] || fail=1
}
check ok 0 'QLAM-BRIDGE 1
carto Idle AttachEngine
triton 18446744073709551617 1 18446744073709551617 1
cobol VO-CREDIT 889 1 889 1
tx
CREDIT VO 889 1
CREDIT LEAN 41 1
CREDIT REPAIRED 16 1
CREDIT TOTAL -946 1
obligation outstanding RESIDUAL-133'
check version-mismatch 2 'QLAM-BRIDGE 2
tx
USD A 1 1
USD B -1 1'
check version-missing 2 'tx
USD A 1 1
USD B -1 1'
check version-malformed 2 'QLAM-BRIDGE one
tx
USD A 1 1'
check unbalanced 1 'QLAM-BRIDGE 1
tx
USD A 100 1
USD B -99 1'
check triton-mismatch 1 'QLAM-BRIDGE 1
triton 1 3 333333333333333333 1000000000000000000
tx
USD A 1 1
USD B -1 1'
check cobol-mismatch 1 'QLAM-BRIDGE 1
cobol ACCT 100 1 99 1
tx
USD A 1 1
USD B -1 1'
check cross-unit 1 'QLAM-BRIDGE 1
tx
USD A 1 1
EUR B -1 1'
check zero-denominator 1 'QLAM-BRIDGE 1
tx
USD A 1 0
USD B -1 1'
echo "tests_fail=$fail"
exit $fail
