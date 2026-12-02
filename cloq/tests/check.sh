#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
command -v "${COQC:-coqc}" >/dev/null || { echo 'UNRESOLVED: coqc unavailable' >&2; exit 2; }
command -v "${COQCHK:-coqchk}" >/dev/null || { echo 'UNRESOLVED: coqchk unavailable' >&2; exit 2; }
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT HUP INT TERM
cp coq/Cloq.v "$tmp/"
{
 printf 'From Coq Require Import ZArith List.\nRequire Import Cloq.\nImport ListNotations.\nOpen Scope Z_scope.\n'
 i=0
 for pair in 'linear linear_exact true' 'pivot pivot_exact true' 'subnormal subnormal_exact true' 'linear wrong_valid_crc false' 'linear nonfinite_answer false' 'bad_crc linear_exact false' 'trailing linear_exact false' 'nonfinite subnormal_exact false'; do
   set -- $pair; i=$((i+1))
   tools/bytes-to-coq.sh request_bytes "fixtures/$1.ksb" | sed "s/request_bytes/req$i/"
   tools/bytes-to-coq.sh response_bytes "fixtures/$2.ksb" | sed "s/response_bytes/res$i/"
   printf 'Example fixture_%s : check req%s res%s = %s.\nProof. vm_compute. reflexivity. Qed.\n' "$i" "$i" "$i" "$3"
 done
} > "$tmp/Fixtures.v"
(cd "$tmp"; "${COQC:-coqc}" Cloq.v; "${COQC:-coqc}" Fixtures.v; "${COQCHK:-coqchk}" -silent Fixtures)
command -v "${Q_BIN:-q}" >/dev/null || { echo 'UNRESOLVED: q unavailable' >&2; exit 2; }
for name in linear pivot subnormal; do tools/run.sh "fixtures/$name.ksb" "$tmp/$name.ksb"; done
if tools/run.sh fixtures/singular.ksb "$tmp/singular.ksb"; then echo 'singular unexpectedly accepted' >&2; exit 1; fi
[ ! -e "$tmp/singular.ksb" ]
printf 'Native integration checks passed.\n'
