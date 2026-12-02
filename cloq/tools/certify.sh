#!/bin/sh
set -eu
[ "$#" -ge 2 ] && [ "$#" -le 3 ] || { echo 'usage: certify.sh request.ksb response.ksb [proof-directory]' >&2; exit 2; }
req=$(realpath "$1"); res=$(realpath "$2")
proof=""; if [ "$#" -eq 3 ]; then proof=$(realpath -m "$3"); fi
cd "$(dirname "$0")/.."
# The checker is bounded to n <= 32; avoid compiling arbitrarily large literal lists.
for f in "$req" "$res"; do [ -f "$f" ] && [ "$(wc -c < "$f")" -le 8500 ] || exit 2; done
command -v "${COQC:-coqc}" >/dev/null || { echo 'UNRESOLVED: coqc unavailable' >&2; exit 2; }
command -v "${COQCHK:-coqchk}" >/dev/null || { echo 'UNRESOLVED: coqchk unavailable' >&2; exit 2; }
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT HUP INT TERM
cp coq/Cloq.v "$tmp/"
{
 printf 'From Coq Require Import ZArith List.\nRequire Import Cloq.\nImport ListNotations.\nOpen Scope Z_scope.\n'
 tools/bytes-to-coq.sh request_bytes "$req"
 tools/bytes-to-coq.sh response_bytes "$res"
 cat <<'V'
Example accepted : check request_bytes response_bytes = true.
Proof. vm_compute. reflexivity. Qed.
Theorem receipt : certified request_bytes response_bytes.
Proof. apply check_sound. exact accepted. Qed.
Print Assumptions receipt.
V
} > "$tmp/Receipt.v"
(cd "$tmp"; "${COQC:-coqc}" Cloq.v; "${COQC:-coqc}" Receipt.v; "${COQCHK:-coqchk}" -silent Receipt)
if [ -n "$proof" ]; then
  mkdir -p "$proof"
  cp "$tmp/Cloq.v" "$tmp/Receipt.v" "$tmp/Cloq.vo" "$tmp/Receipt.vo" "$proof/"
  cp "$req" "$proof/request.ksb"; cp "$res" "$proof/response.ksb"
  (cd "$proof"; sha256sum Cloq.v Receipt.v Cloq.vo Receipt.vo request.ksb response.ksb > manifest.sha256)
fi
printf 'ADMIT: exact backward-error contract (2^-40)\n'
sha256sum "$req" "$res" "$tmp/Receipt.v"
