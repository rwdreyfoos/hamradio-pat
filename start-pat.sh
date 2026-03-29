#!/bin/zsh
# start-pat.sh — Launch Pat and wait for VARA FM to be ready
#
# VARA FM runs inside a UTM Windows VM on both Intel and Apple Silicon Macs.
#
# Usage:
#   ./start-pat.sh              # VARA FM at localhost:8300 (with port-forward)
#   ./start-pat.sh 192.168.64.2 # VARA FM at given VM IP

set -euo pipefail

VARAFM_HOST="${1:-localhost}"
VARAFM_PORT=8300
PAT_CONFIG="$HOME/Library/Application Support/pat/config.json"
PAT_HTTP="http://localhost:8080"

GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m'

echo ""
echo "  Pat + VARA FM Launcher"
echo "  Callsign: KK7JXB"
echo "  VARA FM:  ${VARAFM_HOST}:${VARAFM_PORT}"
echo ""

# ── Update Pat config with correct VARA FM address ────────────────────────────
python3 -c "
import json
with open('$PAT_CONFIG') as f:
    cfg = json.load(f)
cfg['varafm']['addr'] = '${VARAFM_HOST}:${VARAFM_PORT}'
with open('$PAT_CONFIG', 'w') as f:
    json.dump(cfg, f, indent=2)
print('  Config updated: varafm.addr = ${VARAFM_HOST}:${VARAFM_PORT}')
"

# ── Wait for VARA FM ──────────────────────────────────────────────────────────
echo ""
echo "  Waiting for VARA FM on ${VARAFM_HOST}:${VARAFM_PORT}..."
WAIT_SECS=0
MAX_WAIT=120

while ! nc -z -w1 "$VARAFM_HOST" "$VARAFM_PORT" 2>/dev/null; do
  if (( WAIT_SECS >= MAX_WAIT )); then
    echo ""
    echo -e "  ${RED}✗ VARA FM not reachable after ${MAX_WAIT}s.${NC}"
    echo ""
    echo "  Make sure VARA FM is running in your Windows VM, then:"
    echo "    • With VM IP:        ./start-pat.sh <vm-ip>"
    echo "    • With port-forward: ./setup-utm-portforward.sh <vm-ip>  then  ./start-pat.sh"
    echo "    • Find VM IP:        ./find-utm-ip.sh"
    echo ""
    exit 1
  fi
  printf "."
  sleep 2
  (( WAIT_SECS += 2 ))
done

echo ""
echo -e "  ${GREEN}✓ VARA FM is up${NC}"

# ── Start Pat ─────────────────────────────────────────────────────────────────
echo "  Starting Pat web UI..."
echo ""

(sleep 2 && open "$PAT_HTTP") &

exec pat http
