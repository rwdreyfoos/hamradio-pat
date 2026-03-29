#!/bin/zsh
# install-varafm.sh — Download VARA FM and install it into a UTM Windows VM
#
# Works on both Intel and Apple Silicon Macs via UTM virtualization:
#   Intel Mac:         UTM runs a Windows x86_64 VM
#   Apple Silicon Mx:  UTM runs a Windows ARM VM (with built-in x86 emulation)
#
# Usage:
#   ./install-varafm.sh

set -euo pipefail

DOWNLOADS_URL="https://downloads.winlink.org/VARA%20Products/"
DOWNLOAD_DIR="$HOME/hamradio/downloads"
MAC_UTM_IP="192.168.64.1"
SERVE_PORT=8888
ARCH=$(uname -m)

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
RED='\033[0;31m'
BOLD='\033[1m'
NC='\033[0m'

echo ""
echo "  VARA FM Installer for UTM Windows VM"
echo "  ─────────────────────────────────────"
if [[ "$ARCH" == "arm64" ]]; then
  echo "  Mac:  Apple Silicon — Windows ARM VM + built-in x86 emulation"
else
  echo "  Mac:  Intel — Windows x86_64 VM"
fi
echo ""

# ── Check Homebrew ────────────────────────────────────────────────────────────
if ! command -v brew &>/dev/null; then
  echo -e "  ${RED}✗ Homebrew is not installed.${NC}"
  echo "  Install it from https://brew.sh then re-run this script."
  exit 1
fi

# ── Ensure UTM is installed ───────────────────────────────────────────────────
echo "  Checking for UTM..."
if [[ -d "/Applications/UTM.app" ]]; then
  echo -e "  ${GREEN}✓ UTM is installed${NC}"
else
  echo -e "  ${YELLOW}UTM not found — installing via Homebrew...${NC}"
  brew install --cask utm
  if [[ ! -d "/Applications/UTM.app" ]]; then
    echo -e "  ${RED}✗ UTM install failed. Install manually from https://mac.getutm.app${NC}"
    exit 1
  fi
  echo -e "  ${GREEN}✓ UTM installed${NC}"
fi
echo ""

# ── Windows ISO hint ─────────────────────────────────────────────────────────
if [[ ! -d "$HOME/Library/Containers/com.apple.bird" ]] 2>/dev/null; then
  : # skip iCloud check, not reliable
fi

echo -e "  ${YELLOW}Note: You need a Windows VM running in UTM before continuing.${NC}"
if [[ "$ARCH" == "arm64" ]]; then
  echo "  Get a Windows 11 ARM ISO via CrystalFetch (free, Mac App Store)."
else
  echo "  Get a Windows 11 x86_64 ISO from microsoft.com/software-download/windows11"
fi
echo "  Create the VM in UTM: Virtualize → Windows, 8 GB RAM, 64 GB disk, Shared Network."
echo ""

# ── Download latest VARA FM ───────────────────────────────────────────────────
echo "  Checking Winlink downloads page for latest VARA FM..."

PAGE=$(curl -fsSL "$DOWNLOADS_URL")
VARAFM_FILE=$(echo "$PAGE" | grep -oE 'VARA FM v[0-9]+\.[0-9]+\.[0-9]+ setup\.zip' | head -1)

if [[ -z "$VARAFM_FILE" ]]; then
  echo -e "  ${RED}✗ Could not find VARA FM on the downloads page.${NC}"
  echo "  Try visiting: $DOWNLOADS_URL"
  exit 1
fi

VARAFM_ENCODED=$(python3 -c "import urllib.parse; print(urllib.parse.quote('$VARAFM_FILE'))")
VARAFM_URL="${DOWNLOADS_URL}${VARAFM_ENCODED}"
echo -e "  ${GREEN}✓ Found: $VARAFM_FILE${NC}"
echo ""

mkdir -p "$DOWNLOAD_DIR"
ZIP_PATH="$DOWNLOAD_DIR/$VARAFM_FILE"

if [[ -f "$ZIP_PATH" ]]; then
  echo "  Already downloaded: $ZIP_PATH"
else
  echo "  Downloading from Winlink..."
  curl -fL --progress-bar -o "$ZIP_PATH" "$VARAFM_URL"
  echo -e "  ${GREEN}✓ Download complete${NC}"
fi
echo ""

# ── Unzip ─────────────────────────────────────────────────────────────────────
EXTRACT_DIR="$DOWNLOAD_DIR/varafm_latest"
rm -rf "$EXTRACT_DIR"
mkdir -p "$EXTRACT_DIR"

echo "  Extracting installer..."
unzip -q "$ZIP_PATH" -d "$EXTRACT_DIR"

EXE_PATH=$(find "$EXTRACT_DIR" -name "*.exe" | head -1)
if [[ -z "$EXE_PATH" ]]; then
  echo -e "  ${RED}✗ No .exe found inside the zip.${NC}"
  ls "$EXTRACT_DIR"
  exit 1
fi

EXE_NAME=$(basename "$EXE_PATH")
echo -e "  ${GREEN}✓ Installer: $EXE_NAME${NC}"
echo ""

# ── Serve installer to Windows VM ─────────────────────────────────────────────
lsof -ti tcp:$SERVE_PORT | xargs kill -9 2>/dev/null || true

echo "  Starting HTTP server on ${MAC_UTM_IP}:${SERVE_PORT}..."
python3 -m http.server $SERVE_PORT --directory "$EXTRACT_DIR" --bind 0.0.0.0 &
SERVER_PID=$!
sleep 1

if ! kill -0 $SERVER_PID 2>/dev/null; then
  echo -e "  ${RED}✗ HTTP server failed to start.${NC}"
  exit 1
fi

EXE_NAME_ENCODED=$(python3 -c "import urllib.parse; print(urllib.parse.quote('${EXE_NAME}'))")
DOWNLOAD_URL_WIN="http://${MAC_UTM_IP}:${SERVE_PORT}/${EXE_NAME_ENCODED}"
PS_OUTFILE='C:\Windows\Temp\varafm_setup.exe'

echo -e "  ${GREEN}✓ Serving at ${DOWNLOAD_URL_WIN}${NC}"
echo ""
echo -e "  ${BOLD}══════════════════════════════════════════════════════${NC}"
echo -e "  ${BOLD}In your Windows VM, open PowerShell and run this:${NC}"
echo ""
printf "  \033[0;36m\$url = '%s'\033[0m\n" "${DOWNLOAD_URL_WIN}"
printf "  \033[0;36m\$out = '%s'\033[0m\n" "${PS_OUTFILE}"
echo -e "  ${CYAN}Invoke-WebRequest \$url -OutFile \$out${NC}"
echo -e "  ${CYAN}Start-Process \$out -ArgumentList '/S' -Wait${NC}"
echo -e "  ${CYAN}Write-Host 'VARA FM installed.'${NC}"
echo ""
echo -e "  Or as a single line:"
echo ""
printf "  \033[0;36m\$u='%s';\$f='%s';Invoke-WebRequest \$u -OutFile \$f;Start-Process \$f -ArgumentList '/S' -Wait;Write-Host 'Done.'\033[0m\n" "${DOWNLOAD_URL_WIN}" "${PS_OUTFILE}"
echo ""
echo -e "  ${BOLD}══════════════════════════════════════════════════════${NC}"
echo ""
echo -e "  ${YELLOW}Waiting — press Enter here once Windows has finished installing...${NC}"
read -r

kill $SERVER_PID 2>/dev/null || true
echo ""
echo -e "  ${GREEN}✓ Done. VARA FM is installed in your Windows VM.${NC}"
echo ""
echo "  Start VARA FM in Windows, then run:"
echo "    ./start-pat.sh 192.168.64.2    # replace with your VM's IP"
echo ""
echo "  Or check first:  ./varafm-status.sh 192.168.64.2"
echo ""
