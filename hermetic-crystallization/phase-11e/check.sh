#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
# Phase 11.E -- reproducible verification entry point.
# Verifies, in order:
#   1. BLACK-LINALG native C11 (native/black_linalg.c): gcc build
#      with -std=c11 -O3 -Wall -Wextra -Werror, then run; any
#      failure fails the run (exit 1). Runs independently of the
#      Beluga gate, so a missing Beluga binary never hides a C
#      failure.
#   2. BLACK-LINALG independent reference (native/black_linalg_test.c):
#      same gcc build, then run; checks every FSL contract against
#      an independent reference (17/17 CHECKs). Any failure fails
#      the run (exit 1).
#   3. Beluga (beluga/nand.cfg): type-check, coverage, totality.
# Fail-closed: a missing beluga binary is UNRESOLVED (exit 2),
# never a pass. A beluga failure is a failure (exit 1).
# Usage: ./check.sh   (run from the phase-11e delivery directory)
#   Beluga lives off-PATH in the isolated switch; invoke with:
#   PATH=$HOME/workspace/.scratch/phase-11e/beluga-src/_opam/bin:$PATH ./check.sh
set -u
cd "$(dirname "$0")"

if [ -n "$(find beluga native -name '*.py' -print -quit 2>/dev/null)" ]; then
  echo "FAIL: .py files present under beluga/ or native/"
  exit 1
fi

if [ ! -f native/black_linalg.c ]; then
  echo "FAIL: native/black_linalg.c missing from the delivery"
  exit 1
fi
echo "black_linalg: building (gcc -std=c11 -O3 -Wall -Wextra -Werror)"
_bl_tmp="$(mktemp -d)"
if ! gcc -std=c11 -O3 -Wall -Wextra -Werror native/black_linalg.c -o "$_bl_tmp/black_linalg" -lm > "$_bl_tmp/build.log" 2>&1; then
  echo "FAIL: black_linalg.c did not compile"
  cat "$_bl_tmp/build.log"
  exit 1
fi
if ! "$_bl_tmp/black_linalg" > native/black_linalg.check-output.txt 2>&1; then
  echo "FAIL: black_linalg exited nonzero (see native/black_linalg.check-output.txt)"
  exit 1
fi
echo "black_linalg: PASS (exit 0; output in native/black_linalg.check-output.txt)"
rm -rf "$_bl_tmp"

if [ ! -f native/black_linalg_test.c ]; then
  echo "FAIL: native/black_linalg_test.c missing from the delivery"
  exit 1
fi
echo "black_linalg_test: building (gcc -std=c11 -O3 -Wall -Wextra -Werror)"
_blt_tmp="$(mktemp -d)"
if ! gcc -std=c11 -O3 -Wall -Wextra -Werror native/black_linalg_test.c -o "$_blt_tmp/black_linalg_test" -lm > "$_blt_tmp/build.log" 2>&1; then
  echo "FAIL: black_linalg_test.c did not compile"
  cat "$_blt_tmp/build.log"
  exit 1
fi
if ! "$_blt_tmp/black_linalg_test" > native/black_linalg_test.check-output.txt 2>&1; then
  echo "FAIL: black_linalg_test exited nonzero (see native/black_linalg_test.check-output.txt)"
  exit 1
fi
echo "black_linalg_test: PASS (exit 0; output in native/black_linalg_test.check-output.txt)"
rm -rf "$_blt_tmp"

if ! command -v beluga >/dev/null 2>&1; then
  echo "UNRESOLVED: beluga binary not found in PATH"
  echo "Beluga toolchain status: UNRESOLVED (see TOOLCHAIN-RECEIPT.txt)"
  exit 2
fi

echo "beluga: $(beluga --version 2>&1 | head -n 1)"
echo "ocaml: $(ocaml -version 2>&1 | head -n 1)"
echo "beluga: $(command -v beluga)"

beluga beluga/nand.cfg > check-output.txt 2>&1
rc=$?
echo "beluga beluga/nand.cfg exit code: $rc"
if [ "$rc" -ne 0 ]; then
  echo "FAIL: beluga reported errors (see check-output.txt)"
  exit 1
fi
echo "PASS: beluga type-check, coverage, and totality checks succeeded, and black_linalg passed"
exit 0
