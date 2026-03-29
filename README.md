# Pat + VARA FM — Setup Guide

Pat is a cross-platform Winlink client. VARA FM is a Windows-only modem that
runs in a virtual machine. Pat connects to VARA FM over TCP — it doesn't matter
that VARA FM is inside a VM.

Callsign: **KK7JXB** | Grid: **CN87VQ**

---

## Which setup do I use?

| Mac | VM Software | Windows ISO |
| --- | --- | --- |
| Intel (x86_64) | **VirtualBox** | Windows 11 x86_64 |
| Apple Silicon M1/M2/M3/M4 | **UTM** | Windows 11 ARM |

---

## Intel Mac — VirtualBox Setup

### One-time setup

#### 1. Install VirtualBox

```bash
brew install --cask virtualbox
```

#### 2. Create a Windows 11 VM in VirtualBox

- Download Windows 11 x86_64 ISO from microsoft.com/software-download/windows11
- Open VirtualBox → New → name it `Windows`
- RAM: 8 GB, Storage: 64 GB, Network: NAT (default)
- Boot from the ISO and install Windows
- When asked for a product key, click **"I don't have a product key"**

#### 3. Configure networking and install VARA FM

```bash
cd ~/hamradio
./setup-virtualbox.sh    # switches to NAT, adds port forwarding
./install-varafm.sh      # downloads and installs VARA FM into the VM
```

#### 4. Configure Windows Firewall

Inside the Windows VM, open PowerShell as Administrator and run:

```powershell
New-NetFirewallRule -DisplayName "VARA FM" -Direction Inbound -Protocol TCP -LocalPort 8300,8301 -Action Allow
```

### Daily use

```bash
cd ~/hamradio
./start-windows.sh    # starts the Windows VM
```

Once Windows is booted, start **VARA FM** from the Start menu. Then on the Mac:

```bash
./start-pat.sh        # waits for VARA FM, opens Pat at localhost:8080
```

---

## Apple Silicon Mac (M1/M2/M3/M4) — UTM Setup

### One-time setup

#### 1. Get a Windows 11 ARM ISO

Install **CrystalFetch** from the Mac App Store (free). Open it, select
**Windows 11 → ARM64**, and download the ISO (~5 GB).

#### 2. Install UTM and create the Windows VM

```bash
brew install --cask utm
```

Open UTM → **+** → **Virtualize** → **Windows**:

- Select the ARM ISO from CrystalFetch
- RAM: 8 GB, Storage: 64 GB, Network: **Shared Network** (default)
- Boot and install Windows
- When asked for a product key, click **"I don't have a product key"**

#### 3. Install UTM Guest Tools

Inside Windows: UTM menu bar → **Devices → Install Windows Guest Tools** →
run the installer from the CD that appears in File Explorer → restart.

#### 4. Open Firewall Ports for VARA FM

Inside the Windows VM, open PowerShell as Administrator and run:

```powershell
New-NetFirewallRule -DisplayName "VARA FM" -Direction Inbound -Protocol TCP -LocalPort 8300,8301 -Action Allow
```

#### 5. Install VARA FM

On your Mac:

```bash
cd ~/hamradio
./install-varafm.sh
```

This serves the VARA FM installer to the VM. When prompted, paste the
PowerShell command into Windows, wait for it to finish, then press Enter
on the Mac.

### Daily use

Start the Windows VM in UTM, then start **VARA FM** from the Start menu.

Find the VM's IP — in Windows Command Prompt run `ipconfig` and note the
IPv4 address (typically `192.168.64.2`). Then on the Mac:

```bash
cd ~/hamradio
./start-pat.sh 192.168.64.2    # replace with your VM's IP
```

Pat opens at <http://localhost:8080>.

---

## Connecting via VARA FM

In the Pat web UI, click **Connect** and enter a gateway callsign:

```text
varafm:///W7MIR-11
```

Find active VHF/FM gateways near CN87VQ at
[winlink.org/RMSHFMap](https://winlink.org/RMSHFMap) — select **VHF/FM**.

Your radio must be tuned to the gateway's frequency with VARA FM's audio
routed through your interface.

---

## Telnet (no radio needed)

Connect directly to Winlink CMS over the internet — useful for testing:

```bash
pat connect telnet
```

Or use the **Connect** dialog in the Pat web UI and type `telnet`.

---

## Troubleshooting

### VARA FM not reachable

```bash
./varafm-status.sh              # Intel: checks localhost:8300
./varafm-status.sh 192.168.64.2 # Apple Silicon: checks VM IP
```

### Find VM IP (Apple Silicon)

```bash
./find-utm-ip.sh
# or run ipconfig inside the Windows VM
```

### Pat web UI not loading

Pat may not be running. Start it:

```bash
pat http
```

### Connection timeout to gateway

The gateway may be offline or out of range. Try another from the RMS list,
or check radio audio levels and PTT.

---

## Files

| File | Purpose |
| --- | --- |
| `install-varafm.sh` | Download VARA FM and install into Windows VM |
| `setup-virtualbox.sh` | Configure VirtualBox NAT + port forwarding (Intel only) |
| `start-windows.sh` | Start the Windows VM in VirtualBox (Intel only) |
| `start-pat.sh` | Wait for VARA FM, then launch Pat |
| `varafm-status.sh` | Check if VARA FM ports are reachable |
| `find-utm-ip.sh` | Find UTM Windows VM IP (Apple Silicon only) |
| `setup-utm-portforward.sh` | Forward localhost:8300 → UTM VM (Apple Silicon, optional) |
| `migrate-to-utm.sh` | Convert VirtualBox VDI to UTM QCOW2 |

Pat config: `~/Library/Application Support/pat/config.json`
