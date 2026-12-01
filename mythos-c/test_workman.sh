#!/usr/bin/env bash
# test_workman.sh — workman's calculator tests (fixed inputs, expected outputs).
# SPDX-License-Identifier: AGPL-3.0-only
# Copyright (C) 2026 AHMADALIPARR
# Exit 0 on pass, 1 on any failure. Run from mythos-c/.
set -u
cd "$(dirname "$0")"

fail=0
check() {
  # check <name> <input> <expected-stdout>
  local name="$1" input="$2" expected="$3"
  local got
  got=$(printf '%s\n' "$input" | ./workman)
  if [ "$got" = "$expected" ]; then
    echo "ok: $name -> $got"
  else
    echo "FAIL: $name: got '$got', expected '$expected'"
    fail=1
  fi
}

check "add rationals"      "3/4 + 1/2"      "5/4"
check "power right-assoc"  "2^3^2"          "512"
check "thirds"             "1/3 + 1/6"      "1/2"
check "mul reduce"         "(2/3) * 9/4"    "3/2"
check "sub negative"       "1/2 - 3/4"      "-1/4"
check "precedence"         "2 * 3 + 4"      "10"
check "parens"             "2 * (3 + 4)"    "14"
check "div reduce"         "10 / 4"         "5/2"
check "unary minus power"  "-2^2"           "4"
check "negative exponent"  "2^-1"           "1/2"
check "zero"               "0"              "0"
check "integer"            "5"              "5"
check "literal div"        "3/4"            "3/4"
check "nested"             "((1/2 + 1/2) * 3 - 1) / 2" "1"

# multi-line batch
got=$(printf '1/3 + 1/6\n(2/3) * 9/4\n' | ./workman)
if [ "$got" = "$(printf '1/2\n3/2')" ]; then
  echo "ok: batch -> 1/2, 3/2"
else
  echo "FAIL: batch: got '$got'"
  fail=1
fi

# errors must fail (exit 1) and report on stderr
if printf '1/0\n' | ./workman >/dev/null 2>&1; then
  echo "FAIL: 1/0 should fail"; fail=1
else echo "ok: 1/0 fails"; fi
if printf '1 / 0\n' | ./workman >/dev/null 2>&1; then
  echo "FAIL: 1 / 0 should fail"; fail=1
else echo "ok: 1 / 0 fails"; fi
if printf '2 +\n' | ./workman >/dev/null 2>&1; then
  echo "FAIL: '2 +' should fail"; fail=1
else echo "ok: '2 +' fails"; fi
if printf '(1+2\n' | ./workman >/dev/null 2>&1; then
  echo "FAIL: '(1+2' should fail"; fail=1
else echo "ok: '(1+2' fails"; fi

# --dump: binary bytes for "1/2" and "1+2"
got=$(printf '1/2\n' | ./workman --dump)
if [ "$got" = "0100000000000000010000000000000002" ]; then
  echo "ok: dump 1/2 -> $got"
else
  echo "FAIL: dump 1/2: got '$got'"; fail=1
fi
got=$(printf '1+2\n' | ./workman --dump)
if [ "$got" = "0100000000000000010000000000000001010000000000000002000000000000000102" ]; then
  echo "ok: dump 1+2 -> $got"
else
  echo "FAIL: dump 1+2: got '$got'"; fail=1
fi

# --lean: emit Lean defs for the result (numerator/denominator as Int/Nat)
got=$(printf '3/4 + 1/2\n' | ./workman --lean)
if [ "$got" = "$(printf '5/4\ndef workman_result_1_num : Int := 5\ndef workman_result_1_den : Nat := 4')" ]; then
  echo "ok: lean emit -> 5/4 + defs"
else
  echo "FAIL: lean emit: got '$got'"; fail=1
fi

if [ "$fail" -ne 0 ]; then echo "WORKMAN: FAIL"; exit 1; fi
echo "WORKMAN: PASS"
