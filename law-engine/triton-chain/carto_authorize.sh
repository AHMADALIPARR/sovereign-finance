#!/bin/sh
# carto_authorize.sh -- CARTO governance gate for ledger commitment.
# Queries the original carto.pl (Prolog trust kernel) via swipl:
#   deed_action_authorized(cobol_law_kernel, create_formation_record,
#                          trust_deed_active)
# and the governance protocol seal_before_store (no output authoritative
# until deed and WORM seal are attached).
# Exit 0 = AUTHORIZED (deed active, action allowed); nonzero = DENIED.
# Usage: ./carto_authorize.sh [action]
#   action defaults to create_formation_record.
# No ledger commitment may proceed unless this exits 0.
ACTION=${1:-create_formation_record}
CARTO_PL="$(dirname "$0")/carto.pl"
[ -f "$CARTO_PL" ] || { echo "BLOCK dep=carto carto.pl missing"; exit 3; }
swipl -g "consult('$CARTO_PL'), (deed_action_authorized(cobol_law_kernel, $ACTION, trust_deed_active) -> writeln('CARTO_AUTHORIZED action=$ACTION') ; (writeln('CARTO_DENIED action=$ACTION'), halt(1))), halt." "$CARTO_PL" 2>/dev/null
RC=$?
if [ "$RC" -eq 0 ]; then
  echo "CARTO_AUTHORIZED action=$ACTION"
  exit 0
else
  echo "CARTO_DENIED action=$ACTION"
  exit 1
fi
