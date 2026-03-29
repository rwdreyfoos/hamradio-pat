#!/bin/zsh
# setup-virtualbox.sh — Configure VirtualBox Windows VM for Pat + VARA FM
#
# Switches the VM to NAT with port forwarding so VARA FM is always
# reachable at localhost:8300 from the Mac — no need to look up the VM IP.

set -euo pipefail

VM_NAME="Windows"
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo ""
echo "  VirtualBox Setup for Pat + VARA FM"
echo "  ────────────────────────────────────"
echo ""

# ── Stop / discard saved state ────────────────────────────────────────────────
VM_STATE=$(VBoxManage showvminfo "$VM_NAME" --machinereadable 2>/dev/null \
  | grep '^VMState=' | cut -d'"' -f2)

if [[ "$VM_STATE" == "running" ]]; then
  echo "  Stopping VM..."
  VBoxManage controlvm "$VM_NAME" acpipowerbutton
  sleep 8
fi

if [[ "$VM_STATE" == "saved" ]]; then
  echo -e "  ${YELLOW}Discarding saved state...${NC}"
  VBoxManage discardstate "$VM_NAME"
  echo -e "  ${GREEN}✓ Saved state discarded${NC}"
fi

# ── Switch to NAT ─────────────────────────────────────────────────────────────
echo "  Configuring NAT networking..."
VBoxManage modifyvm "$VM_NAME" --nic1 nat
echo -e "  ${GREEN}✓ Network set to NAT${NC}"

# ── Add port forwarding for VARA FM ──────────────────────────────────────────
echo "  Setting up port forwarding for VARA FM..."

# Remove existing rules if present
VBoxManage modifyvm "$VM_NAME" --natpf1 delete "varafm-ctrl" 2>/dev/null || true
VBoxManage modifyvm "$VM_NAME" --natpf1 delete "varafm-data" 2>/dev/null || true

# Add fresh rules
VBoxManage modifyvm "$VM_NAME" --natpf1 "varafm-ctrl,tcp,,8300,,8300"
VBoxManage modifyvm "$VM_NAME" --natpf1 "varafm-data,tcp,,8301,,8301"

echo -e "  ${GREEN}✓ localhost:8300 → VM:8300 (VARA FM control)${NC}"
echo -e "  ${GREEN}✓ localhost:8301 → VM:8301 (VARA FM data)${NC}"

# ── Update Pat config ─────────────────────────────────────────────────────────
PAT_CONFIG="$HOME/Library/Application Support/pat/config.json"
python3 -c "
import json
with open('$PAT_CONFIG') as f:
    cfg = json.load(f)
cfg['varafm']['addr'] = 'localhost:8300'
with open('$PAT_CONFIG', 'w') as f:
    json.dump(cfg, f, indent=2)
"
echo -e "  ${GREEN}✓ Pat config updated: varafm.addr = localhost:8300${NC}"

echo ""
echo "  All done. Now start the VM and VARA FM:"
echo ""
echo "    ./start-windows.sh      # starts the Windows VM"
echo "    ./start-pat.sh          # waits for VARA FM, then opens Pat"
echo ""
