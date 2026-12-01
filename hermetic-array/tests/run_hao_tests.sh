# HERMETIC-Ω (hermetic-array) · tests/run_hao_tests.sh
# SPDX-License-Identifier: LicenseRef-Sovereign-Leviathan-SL-AGPL3-001
# License-ID: SL-AGPL3-001 | Covenant-Version: 1.0
# Copyright (C) 2026 SnapKittyWest. Ahmad Ali Parr, Bel Esprit D'Accord Irrevocable Trust.
# Dual-licensed: GNU AGPL-3.0 (LICENSE) or the Sovereign Leviathan additional terms (LICENSE-SOVEREIGN-LEVIATHAN).
# Hark, though this node be but a spark,
# Its covenant endureth through the dark.

# HERMETIC ARRAY Ω (HAΩ)
# Copyright (C) 2026 AHMAD ALI PARR
#
# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU Affero General Public License as published by
# the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU Affero General Public License for more details.
#
# You should have received a copy of the GNU Affero General Public License
# along with this program.  If not, see <https://www.gnu.org/licenses/>.

# HAΩ source-language test runner (additions only).
#   sh tests/run_hao_tests.sh path/to/hao-lang
# Run from the repository root. Three kinds of check:
#   1. grammar/hao.ebnf and the parser agree on every primitive glyph: each
#      glyph production in the grammar must list exactly the glyphs that
#      `hao-lang --glyphs` reports for it; grammars/hao.tmLanguage.json must
#      contain every glyph too.
#   2. tests/hao/NAME.hao: run with the flags on its "# flags:" line; stdout and
#      stderr together must equal tests/hao/NAME.expected, and the exit status
#      must equal the "# exit:" line (default 0). Negative tests expect 1
#      (runtime error) or 2 (syntax error).
#   3. examples/NAME.hao and linguist/samples/NAME.hao: output must equal
#      tests/hao/examples/NAME.expected.
# If CBQN is set to a CBQN binary, files with "# cbqn: reference" are also run
# under CBQN, and CBQN's output must equal the same .expected file.

HL=${1:-bin-ccomp/hao-lang}
LC_ALL=C
export LC_ALL
fail=0
pass=0
tmp=${TMPDIR:-/tmp}/hao-lang-test.$$
ok() { echo "PASS $1"; pass=$((pass + 1)); }
bad() { echo "FAIL $1"; fail=$((fail + 1)); }

# 1. grammar ↔ parser glyph correspondence
total=0
for prod in fn_glyph_bqn fn_glyph_hao fn_glyph_kernel fn_glyph_apl mod1_glyph_bqn mod1_glyph_apl mod2_glyph_bqn mod2_glyph_apl; do
  sed -n "/^$prod *=/,/^ *;/p" grammar/hao.ebnf | sed 's/(\*.*\*)//g' | grep -o '"[^"]*"' | sed 's/^"//; s/"$//' | sort > "$tmp.g"
  "$HL" --glyphs | awk -v p="$prod" '$1 == p { print $2 }' | sort > "$tmp.p"
  n=$(wc -l < "$tmp.p" | tr -d ' ')
  total=$((total + n))
  if [ -s "$tmp.g" ] && cmp -s "$tmp.g" "$tmp.p"; then
    ok "grammar $prod ($n glyphs)"
  else
    bad "grammar $prod (grammar < > parser)"
    diff "$tmp.g" "$tmp.p"
  fi
done
declared=$(sed -n 's/.*Primitive glyphs (\([0-9]*\)).*/\1/p' grammar/hao.ebnf)
if [ "$declared" = "$total" ]; then ok "grammar glyph count $total"; else bad "grammar glyph count: header says $declared, parser has $total"; fi

# the TextMate grammar (grammars/hao.tmLanguage.json) contains every glyph
"$HL" --glyphs | awk '{ print $2 }' > "$tmp.p"
missing=$(while IFS= read -r g; do grep -F -q -- "$g" grammars/hao.tmLanguage.json || printf " %s" "$g"; done < "$tmp.p")
if [ -z "$missing" ]; then ok "TextMate grammar lists all $total glyphs"; else bad "TextMate grammar is missing:$missing"; fi

# 2. and 3. programs with expected output
run_case() {   # $1 = source file, $2 = expected file, $3 = label
  src=$1; exp=$2; label=$3
  flags=$(sed -n 's/^# flags:[ ]*//p' "$src" | head -n 1)
  want=$(sed -n 's/^# exit:[ ]*//p' "$src" | head -n 1)
  [ -n "$want" ] || want=0
  if [ ! -f "$exp" ]; then bad "$label (missing $exp)"; return; fi
  "$HL" $flags "$src" > "$tmp.out" 2>&1
  got=$?
  if [ "$got" -ne "$want" ]; then
    bad "$label (exit $got, expected $want)"
    cat "$tmp.out"
  elif ! cmp -s "$tmp.out" "$exp"; then
    bad "$label (output differs)"
    diff "$exp" "$tmp.out"
  else
    ok "$label"
  fi
  if [ -n "$CBQN" ] && grep -q '^# cbqn: reference' "$src"; then
    if "$CBQN" "$src" > "$tmp.out" 2>&1 && cmp -s "$tmp.out" "$exp"; then
      ok "$label (CBQN reference)"
    else
      bad "$label (CBQN reference)"
      diff "$exp" "$tmp.out"
    fi
  fi
}

for t in tests/hao/*.hao; do
  run_case "$t" "tests/hao/$(basename "$t" .hao).expected" "$(basename "$t" .hao)"
done
for t in examples/*.hao; do
  run_case "$t" "tests/hao/examples/$(basename "$t" .hao).expected" "examples/$(basename "$t")"
done
# the Linguist samples are copies of examples and must give the same output
for t in linguist/samples/*.hao; do
  run_case "$t" "tests/hao/examples/$(basename "$t" .hao).expected" "linguist/samples/$(basename "$t")"
done

rm -f "$tmp.g" "$tmp.p" "$tmp.out"
echo "hao tests: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
