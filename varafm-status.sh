#!/bin/zsh
# varafm-status.sh — Check if VARA FM is reachable and get its version/status
#
# Usage:
#   ./varafm-status.sh              # checks localhost:8300
#   ./varafm-status.sh 192.168.64.2 # checks VM IP

HOST="${1:-localhost}"
CTRL_PORT=8300
DATA_PORT=8301

echo ""
echo "  VARA FM Status Check"
echo "  Target: ${HOST}:${CTRL_PORT}"
echo ""

# Check control port
if nc -z -w2 "$HOST" "$CTRL_PORT" 2>/dev/null; then
  echo "  ✓ Control port ${CTRL_PORT}: OPEN"
else
  echo "  ✗ Control port ${CTRL_PORT}: NOT REACHABLE"
  echo ""
  echo "  VARA FM does not appear to be running or is not reachable."
  echo "  Check that:"
  echo "    • Windows VM is running in UTM"
  echo "    • VARA FM is started inside the VM"
  echo "    • Windows Firewall allows ports 8300 and 8301"
  echo ""
  exit 1
fi

# Check data port
if nc -z -w2 "$HOST" "$DATA_PORT" 2>/dev/null; then
  echo "  ✓ Data port    ${DATA_PORT}: OPEN"
else
  echo "  ✗ Data port    ${DATA_PORT}: NOT REACHABLE"
fi

# Try to get VARA FM version via control socket
echo ""
echo "  Querying VARA FM..."
RESPONSE=$(echo "VERSION" | nc -w2 "$HOST" "$CTRL_PORT" 2>/dev/null || echo "")

if [[ -n "$RESPONSE" ]]; then
  echo "  VARA FM says: $RESPONSE"
else
  echo "  (No response to VERSION query — VARA FM may be busy or initializing)"
fi

echo ""
echo "  Ready for Pat. Run: ./start-pat.sh ${HOST}"
echo ""
