#!/bin/zsh
# setup-utm-portforward.sh — Forward VARA FM ports from Mac localhost to UTM VM
#
# Use this if your UTM VM is in "Emulated VLAN" (shared) network mode.
# This maps localhost:8300 and localhost:8301 on your Mac to the same ports
# inside the Windows VM, so start-pat.sh can use localhost instead of the VM IP.
#
# Usage:
#   ./setup-utm-portforward.sh 192.168.64.2    # replace with your VM's IP

set -euo pipefail

VM_IP="${1:-}"

if [[ -z "$VM_IP" ]]; then
  echo ""
  echo "  Usage: ./setup-utm-portforward.sh <vm-ip>"
  echo "  Run ./find-utm-ip.sh first to find the VM IP."
  echo ""
  exit 1
fi

echo ""
echo "  Setting up port forwards: Mac localhost → Windows VM ($VM_IP)"
echo ""

# Kill any existing forwards on these ports
for port in 8300 8301; do
  existing=$(sudo pfctl -s nat 2>/dev/null | grep "rdr.*$port" || true)
  if [[ -n "$existing" ]]; then
    echo "  Clearing existing forward on port $port"
  fi
done

# Build pf rules
RULES=$(cat <<EOF
rdr pass on lo0 proto tcp from any to 127.0.0.1 port 8300 -> $VM_IP port 8300
rdr pass on lo0 proto tcp from any to 127.0.0.1 port 8301 -> $VM_IP port 8301
EOF
)

echo "$RULES" | sudo pfctl -f - 2>/dev/null
sudo pfctl -e 2>/dev/null || true

echo "  ✓ Port 8300 (VARA FM control) → $VM_IP:8300"
echo "  ✓ Port 8301 (VARA FM data)    → $VM_IP:8301"
echo ""
echo "  Now run: ./start-pat.sh"
echo "  (uses localhost:8300, which forwards to your Windows VM)"
echo ""
echo "  To remove forwards when done:"
echo "    sudo pfctl -d"
echo ""
