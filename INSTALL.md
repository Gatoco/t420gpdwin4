# Installation Guide

Detailed step-by-step guide for installing t420gpdwin4 on a fresh system.

## Prerequisites

- ThinkPad T420 with Debian-based Linux (Xfce4 recommended)
- GPD Win 4 with Arch Linux (KDE Plasma Wayland)
- Ethernet cable for direct connection
- GitHub account (to clone the repo)

---

## Step 1: Clone the Repository

On the **ThinkPad T420**:

```bash
cd ~
git clone https://github.com/Gatoco/t420gpdwin4.git
cd t420gpdwin4
```

---

## Step 2: Install Dependencies on ThinkPad T420

### 2.1: Add Xpra Repository

```bash
# Download and add the Xpra GPG key
sudo wget -O /usr/share/keyrings/xpra.asc https://xpra.org/xpra.asc

# Add Xpra repository for Debian Trixie
sudo wget -O /etc/apt/sources.list.d/xpra.sources \
  https://raw.githubusercontent.com/Xpra-org/xpra/master/packaging/repos/trixie/xpra.sources

# Update package lists
sudo apt update
```

**Note:** If you use a different Debian version, replace `trixie` with `bookworm` (Debian 12) or `bullseye` (Debian 11).

### 2.2: Install Xpra and sshpass

```bash
sudo apt install xpra sshpass
```

### 2.3: Disable Xpra Socket (if installed)

The system may have an Xpra socket service that interferes:

```bash
sudo systemctl stop xpra-server.socket
sudo systemctl disable xpra-server.socket
```

---

## Step 3: Install Dependencies on GPD Win 4

### 3.1: Install Xpra

```bash
sudo pacman -S xpra
```

### 3.2: Install Optional: v4l2loopback (for camera streaming)

```bash
sudo pacman -S v4l2loopback-dkms
```

---

## Step 4: Configure Network

### 4.1: Assign Static IPs (Ethernet Direct Connection)

Connect an ethernet cable between both machines.

**On ThinkPad T420:**

```bash
sudo ip addr add 192.168.10.1/24 dev eth0
```

**On GPD Win 4:**

```bash
sudo ip addr add 192.168.10.2/24 dev eth0
sudo ip route add 192.168.10.0/24 dev eth0
```

### 4.2: Verify Connection

From T420:
```bash
ping -c 3 192.168.10.2
```

From GPD:
```bash
ping -c 3 192.168.10.1
```

---

## Step 5: Configure the Project

### 5.1: Create config.sh

```bash
cp config.example.sh config.sh
nano config.sh
```

Edit with your values:

```bash
GPD_WIFI="192.168.1.17"      # GPD WiFi IP
GPD_ETH="192.168.10.2"       # GPD Ethernet IP
T420_ETH="192.168.10.1"      # T420 Ethernet IP
GPD_USER="iwakura"            # GPD SSH user
GPD_PASS="yourpassword"       # GPD SSH password
XPRA_PORT=14501              # Xpra server port
TITLE="ThinkPad T420"         # Window title
```

### 5.2: Install Scripts

```bash
chmod +x install.sh
./install.sh
```

This will:
- Copy scripts to `~/.local/bin/`
- Install the fish function at `~/.config/fish/functions/`
- Create `config.sh` from the example if it does not exist

---

## Step 6: Test the Connection

### 6.1: Start the Session

```bash
t420gpdwin4 start
```

Expected output:
```
[1/3] Configuring ethernet on GPD (192.168.10.2)...
    OK (ethernet 192.168.10.1 <-> 192.168.10.2)
[2/3] Starting Xpra shadow server on T420 (jpeg encoding, low latency)...
    OK (port 14501 on 192.168.10.1)
[3/3] Connecting from GPD Win 4 (Wayland, OpenGL)...
    OK (connected)

[+] ALL ACTIVE via Xpra (ethernet)
    Screen:    T420 :0 -> GPD (window "ThinkPad T420", jpeg q80)
    Keyboard:  Xpra input forwarding
    Mouse:     Xpra input forwarding
    Audio:     Xpra audio forwarding (opus)
    Ping:      ~2-3ms (ethernet) | Frame latency: ~65ms

    Ctrl+Alt+Shift+Q to disconnect.
```

### 6.2: Check Status

```bash
t420gpdwin4 status
```

### 6.3: Stop the Session

```bash
t420gpdwin4 stop
```

---

## Step 7: Troubleshooting

### Problem: Xpra shadow server fails to start

**Symptom:** `[!] Error: failed to start Xpra shadow server`

**Solution:**
```bash
# Stop the system socket service
sudo systemctl stop xpra-server.socket
sudo systemctl disable xpra-server.socket

# Clean up old socket files
rm -rf /run/user/1000/xpra/0
```

### Problem: GPD ethernet IP is removed after reboot

**Symptom:** Ethernet ping fails even though cable is connected

**Solution:** NetworkManager may be managing eth0. Configure it to ignore the interface:

Create `/etc/NetworkManager/conf.d/ignore-eth0.conf`:
```ini
[keyfile]
unmanaged-devices=interface-name:eth0
```

Then:
```bash
sudo systemctl reload NetworkManager
```

Or assign the IP persistently using systemd-networkd.

### Problem: Connection timeout on GPD client

**Symptom:** `failed to connect to tcp://...` in xpra-attach.log

**Solution:** Check firewall on T420:
```bash
sudo iptables -L -n | grep 14501
# If blocked, allow:
sudo iptables -A INPUT -p tcp --dport 14501 -j ACCEPT
```

### Problem: Slow video / high latency

**Solution:**
- Always use ethernet direct connection instead of WiFi
- Reduce video quality: edit `scripts/t420gpdwin4.sh` and change `--quality=80` to a lower value
- On T420, close unnecessary applications to reduce screen change detection overhead

---

## Reinstalling on a New Machine

If you need to reinstall on a new machine (e.g., after reinstalling Debian on T420):

```bash
# 1. Clone the repo
git clone https://github.com/Gatoco/t420gpdwin4.git
cd t420gpdwin4

# 2. Follow Steps 2-6 above (install deps, configure network, etc.)

# 3. Edit config.sh with the new machine's IPs

# 4. Run install
./install.sh

# 5. Start
t420gpdwin4 start
```

The scripts do not store any state locally - everything is configured via `config.sh`.
