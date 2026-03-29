#!/bin/zsh
# migrate-to-utm.sh — Convert VirtualBox Windows VM to UTM
#
# Converts the existing VirtualBox VDI disk to QCOW2 format for UTM,
# then prints step-by-step instructions for importing it into UTM.

set -euo pipefail

VDI_PATH="$HOME/VirtualBox VMs/Windows/Windows.vdi"
OUTPUT_DIR="$HOME/hamradio/downloads"
QCOW2_PATH="$OUTPUT_DIR/Windows.qcow2"

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BOLD='\033[1m'
NC='\033[0m'

echo ""
echo "  VirtualBox → UTM Migration"
echo "  ───────────────────────────"
echo ""

# ── Verify source disk exists ─────────────────────────────────────────────────
if [[ ! -f "$VDI_PATH" ]]; then
  echo -e "  ${RED}✗ VDI not found at: $VDI_PATH${NC}"
  exit 1
fi

VDI_SIZE=$(du -sh "$VDI_PATH" | cut -f1)
echo -e "  ${GREEN}✓ Found VDI: $VDI_PATH ($VDI_SIZE)${NC}"
echo ""

# ── Ensure qemu-img is installed ──────────────────────────────────────────────
echo "  Checking for qemu-img..."
if ! command -v qemu-img &>/dev/null; then
  echo -e "  ${YELLOW}qemu not found — installing via Homebrew...${NC}"
  brew install qemu
  echo -e "  ${GREEN}✓ qemu installed${NC}"
else
  echo -e "  ${GREEN}✓ qemu-img is available${NC}"
fi
echo ""

# ── Make sure VirtualBox VM is shut down ──────────────────────────────────────
echo "  Checking VirtualBox VM state..."
VM_STATE=$(VBoxManage showvminfo "Windows" --machinereadable 2>/dev/null \
  | grep '^VMState=' | cut -d'"' -f2 || echo "unknown")

if [[ "$VM_STATE" == "running" ]]; then
  echo -e "  ${YELLOW}Windows VM is running — shutting it down...${NC}"
  VBoxManage controlvm "Windows" acpipowerbutton
  echo "  Waiting for shutdown..."
  sleep 10
  # Force off if still running
  VM_STATE=$(VBoxManage showvminfo "Windows" --machinereadable 2>/dev/null \
    | grep '^VMState=' | cut -d'"' -f2 || echo "unknown")
  if [[ "$VM_STATE" == "running" ]]; then
    VBoxManage controlvm "Windows" poweroff
    sleep 3
  fi
  echo -e "  ${GREEN}✓ VM shut down${NC}"
else
  echo -e "  ${GREEN}✓ VM is not running${NC}"
fi
echo ""

# ── Convert VDI → QCOW2 ──────────────────────────────────────────────────────
mkdir -p "$OUTPUT_DIR"

if [[ -f "$QCOW2_PATH" ]]; then
  echo -e "  ${YELLOW}QCOW2 already exists at $QCOW2_PATH${NC}"
  echo -n "  Overwrite? [y/N] "
  read -r REPLY
  if [[ "$REPLY" != "y" && "$REPLY" != "Y" ]]; then
    echo "  Skipping conversion — using existing file."
    echo ""
  else
    rm -f "$QCOW2_PATH"
    DO_CONVERT=1
  fi
else
  DO_CONVERT=1
fi

if [[ "${DO_CONVERT:-0}" == "1" ]]; then
  echo "  Converting VDI → QCOW2..."
  echo "  Source: $VDI_PATH"
  echo "  Output: $QCOW2_PATH"
  echo "  (This will take several minutes for a 37 GB disk)"
  echo ""
  qemu-img convert -p -O qcow2 "$VDI_PATH" "$QCOW2_PATH"
  echo ""
  QCOW2_SIZE=$(du -sh "$QCOW2_PATH" | cut -f1)
  echo -e "  ${GREEN}✓ Conversion complete — $QCOW2_SIZE${NC}"
fi
echo ""

# ── Print UTM import instructions ─────────────────────────────────────────────
QCOW2_ABS=$(realpath "$QCOW2_PATH")

echo -e "  ${BOLD}══════════════════════════════════════════════════════${NC}"
echo -e "  ${BOLD}Now import the disk into UTM:${NC}"
echo ""
echo "  1. Open UTM  (Applications → UTM)"
echo ""
echo "  2. Click the + button → Virtualize → Other"
echo ""
echo "  3. On the 'Boot Device' screen:"
echo "       • Select 'None' (no ISO — we're booting from existing disk)"
echo "       • Click Continue"
echo ""
echo "  4. Hardware screen:"
echo "       • Architecture: x86_64"
echo "       • RAM: 8192 MB"
echo "       • Click Continue"
echo ""
echo "  5. Storage screen:"
echo "       • Uncheck 'Create a new image file'"
echo "       • Click Continue"
echo ""
echo "  6. Shared Directory: skip → Continue"
echo ""
echo "  7. Summary screen:"
echo "       • Name it: Windows"
echo "       • Click Save  (do NOT start the VM yet)"
echo ""
echo "  8. In the VM list, right-click 'Windows' → Edit"
echo "       • Go to the 'Drives' section"
echo "       • Delete the empty drive that was created"
echo "       • Click 'New Drive' → 'Import' and select:"
echo ""
echo -e "       ${BOLD}$QCOW2_ABS${NC}"
echo ""
echo "       • Set interface to: VirtIO (or IDE if VirtIO won't boot)"
echo "       • Save"
echo ""
echo "  9. Start the VM — Windows should boot normally"
echo ""
echo -e "  ${BOLD}══════════════════════════════════════════════════════${NC}"
echo ""
echo "  Once Windows is booted in UTM, come back and run:"
echo "    ./install-varafm.sh"
echo ""
