#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
# Phase 11.E -- reproducible verification entry point.
# Fail-closed: a missing beluga binary is UNRESOLVED (exit 2),
# never a pass. A beluga failure is a failure (exit 1).
# Usage: ./check.sh   (run from the phase-11e delivery directory)
set -u
cd "$(dirname "$0")"

if ! command -v beluga >/dev/null 2>&1; then
  echo "UNRESOLVED: beluga binary not found in PATH"
  echo "Beluga toolchain status: UNRESOLVED (see TOOLCHAIN-RECEIPT.txt)"
  exit 2
fi

echo "beluga: $(beluga --version 2>&1 | head -n 1)"
echo "ocaml: $(ocaml -version 2>&1 | head -n 1)"
echo "beluga: $(command -v beluga)"

if [ -n "$(find beluga -name '*.py' -print -quit 2>/dev/null)" ]; then
  echo "FAIL: .py files present under beluga/"
  exit 1
fi

beluga beluga/nand.cfg > check-output.txt 2>&1
rc=$?
echo "beluga beluga/nand.cfg exit code: $rc"
if [ "$rc" -ne 0 ]; then
  echo "FAIL: beluga reported errors (see check-output.txt)"
  exit 1
fi
echo "PASS: beluga type-check, coverage, and totality checks succeeded"
exit 0
