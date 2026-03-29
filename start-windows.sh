#!/bin/zsh
# start-windows.sh — Start the Windows VM in VirtualBox (headless)
#
# Runs Windows in the background. The VM window appears in VirtualBox.
# Start VARA FM inside Windows, then run ./start-pat.sh

set -euo pipefail

VM_NAME="Windows"
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo ""
VM_STATE=$(VBoxManage showvminfo "$VM_NAME" --machinereadable 2>/dev/null \
  | grep '^VMState=' | cut -d'"' -f2)

if [[ "$VM_STATE" == "running" ]]; then
  echo -e "  ${GREEN}✓ Windows VM is already running${NC}"
elif [[ "$VM_STATE" == "saved" ]]; then
  echo "  Resuming Windows VM from saved state..."
  VBoxManage startvm "$VM_NAME" --type gui
  echo -e "  ${GREEN}✓ VM resuming${NC}"
else
  echo "  Starting Windows VM..."
  VBoxManage startvm "$VM_NAME" --type gui
  echo -e "  ${GREEN}✓ VM starting${NC}"
fi

echo ""
echo "  Once Windows is booted, start VARA FM, then run:"
echo "    ./start-pat.sh"
echo ""
