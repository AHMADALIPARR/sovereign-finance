#!/bin/sh
set -eu
# Only unsigned numeric bytes are emitted. Never interpolate file content as code.
[ "$#" -eq 2 ] || exit 2
case "$1" in request_bytes|response_bytes) ;; *) exit 2;; esac
[ -f "$2" ] || exit 2
printf 'Definition %s : list Z := [' "$1"
od -An -v -tu1 "$2" | awk '{for(i=1;i<=NF;i++){if(n++)printf ";";printf "%s",$i}}'
printf '].\n'
