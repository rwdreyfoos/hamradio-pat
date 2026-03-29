#!/bin/zsh
# find-utm-ip.sh — Find the IP address of a running UTM Windows VM
#
# UTM VMs appear as network interfaces on the Mac host.
# Run this while the Windows VM is running to find the IP to pass to start-pat.sh

echo ""
echo "  Scanning for UTM virtual network interfaces..."
echo ""

# UTM typically creates a vmnet or bridge interface
# The VM gets an IP in the 192.168.64.x range by default

FOUND=0
for iface in $(ifconfig -l); do
  if [[ "$iface" == bridge* ]] || [[ "$iface" == vmenet* ]]; then
    IP=$(ipconfig getifaddr "$iface" 2>/dev/null || true)
    if [[ -n "$IP" ]]; then
      echo "  Interface: $iface  →  Host IP: $IP"
      FOUND=1
    fi
  fi
done

if (( FOUND == 0 )); then
  echo "  No UTM bridge interfaces found."
  echo "  Make sure your Windows VM is running in UTM."
  echo ""
  echo "  All current network interfaces:"
  ifconfig -l | tr ' ' '\n' | while read iface; do
    IP=$(ipconfig getifaddr "$iface" 2>/dev/null || true)
    [[ -n "$IP" ]] && echo "    $iface: $IP"
  done
fi

echo ""
echo "  To find the Windows VM's own IP:"
echo "    1. In the Windows VM, open Command Prompt"
echo "    2. Run:  ipconfig"
echo "    3. Look for the IPv4 address on the Ethernet adapter"
echo ""
echo "  Then run:  ./start-pat.sh <windows-vm-ip>"
echo ""
