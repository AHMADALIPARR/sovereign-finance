#!/bin/sh
set -eu
[ "$#" -eq 2 ] || { echo 'usage: run.sh request.ksb response.ksb' >&2; exit 2; }
req=$(realpath "$1"); out=$(realpath -m "$2")
[ "$req" != "$out" ] || { echo 'request and output must differ' >&2; exit 2; }
cd "$(dirname "$0")/.."
command -v "${Q_BIN:-q}" >/dev/null || { echo 'UNRESOLVED: q unavailable' >&2; exit 2; }
# Preserve the exact input snapshot used by both runtimes.
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT HUP INT TERM
cp "$req" "$tmp/request.ksb"
CLOQ_IN="$tmp/request.ksb" CLOQ_OUT="$tmp/response.ksb" "${Q_BIN:-q}" q/main.q -q
[ -s "$tmp/response.ksb" ] || exit 1
tools/certify.sh "$tmp/request.ksb" "$tmp/response.ksb" "$out.proof"
cp "$tmp/response.ksb" "$out"
