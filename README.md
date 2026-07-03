# t420gpdwin4

Remote desktop from ThinkPad T420 to GPD Win 4 via Xpra. Screen sharing with keyboard, mouse, and audio forwarding over a direct ethernet connection for minimum latency.

## What it does

- Shares the ThinkPad T420 display `:0` as a resizable window on the GPD Win 4
- Forwards keyboard and mouse input from GPD back to T420
- Forwards audio from T420 to GPD (opus codec)
- Uses direct ethernet cable between both machines (~2-3ms ping)
- Automatic fallback to WiFi if ethernet is not available
- Also includes a camera streaming script (bonus)

## Architecture

```
ThinkPad T420 (Debian Xfce4)              GPD Win 4 (Arch Linux KDE Wayland)
        |                                          |
   Xpra Shadow Server                      Xpra Client (GTK3/Wayland)
   Port 14501/tcp                         Connects via TCP
        |                                          |
   Ethernet (192.168.10.x)          <------->   Ethernet (192.168.10.x)
   WiFi (192.168.1.15)             <------->   WiFi (192.168.1.17)
```

## Requirements

### On ThinkPad T420 (server)
- Debian-based Linux with X11
- `xpra` (v4 or v6 from official repo)
- `sshpass`
- Ethernet interface

### On GPD Win 4 (client)
- Arch Linux with Wayland
- `xpra` (from official repos)
- Wayland session (KDE Plasma)

## Quick Start

```bash
# 1. Clone the repo
git clone https://github.com/Gatoco/t420gpdwin4.git
cd t420gpdwin4

# 2. Install
chmod +x install.sh
./install.sh

# 3. Edit config with your credentials
nano config.sh

# 4. Start
t420gpdwin4 start

# 5. Stop
t420gpdwin4 stop

# 6. Check status
t420gpdwin4 status
```

## Configuration

Copy `config.example.sh` to `config.sh` and edit:

```bash
GPD_WIFI="192.168.1.17"      # GPD WiFi IP
GPD_ETH="192.168.10.2"       # GPD Ethernet IP
T420_ETH="192.168.10.1"      # T420 Ethernet IP
GPD_USER="iwakura"            # GPD SSH user
GPD_PASS="yourpassword"       # GPD SSH password
XPRA_PORT=14501               # Xpra server port
TITLE="ThinkPad T420"         # Window title on GPD
```

## Manual Installation

### ThinkPad T420

```bash
# Add Xpra repository (Debian)
wget -O /usr/share/keyrings/xpra.asc https://xpra.org/xpra.asc
wget -O /etc/apt/sources.list.d/xpra.sources \
  https://raw.githubusercontent.com/Xpra-org/xpra/master/packaging/repos/trixie/xpra.sources
apt update
apt install xpra sshpass

# Disable Xpra socket if installed (conflicts)
sudo systemctl stop xpra-server.socket
sudo systemctl disable xpra-server.socket
```

### GPD Win 4

```bash
# Arch Linux
sudo pacman -S xpra
```

### Direct Ethernet Connection

For minimum latency, connect both machines with an ethernet cable and assign static IPs:

**On ThinkPad T420:**
```bash
sudo ip addr add 192.168.10.1/24 dev eth0
```

**On GPD Win 4:**
```bash
sudo ip addr add 192.168.10.2/24 dev eth0
sudo ip route add 192.168.10.0/24 dev eth0
```

## Usage

### t420gpdwin4.sh

```bash
t420gpdwin4 start      # Start remote desktop session
t420gpdwin4 stop       # Stop session
t420gpdwin4 status     # Show connection status and latency
t420gpdwin4 restart    # Restart session
```

### cam-stream.sh (bonus)

Stream the ThinkPad webcam to GPD as a virtual camera:

```bash
cam-stream.sh start     # Start camera stream
cam-stream.sh stop      # Stop stream
cam-stream.sh status    # Check status
```

Requires `v4l2loopback` on GPD and `ffmpeg` on both machines.

## Performance

| Metric | Value |
|--------|-------|
| Ethernet ping | ~2-3ms |
| Frame latency | ~65ms |
| Encoding | JPEG quality 80 |
| Bandwidth | ~5-10 Mbps |

## Troubleshooting

### Xpra shadow server fails to start

Check if `xpra-server.socket` is interfering:

```bash
sudo systemctl stop xpra-server.socket
sudo systemctl disable xpra-server.socket
```

### GPD ethernet IP not persisting

NetworkManager may remove the static IP. Use `ip addr add` in a persistent way or configure NetworkManager to ignore the ethernet interface.

### Connection times out on GPD client

Check firewall on T420 allows port 14501:
```bash
sudo iptables -L -n | grep 14501
```

### Low FPS or choppy video

- Use ethernet instead of WiFi
- Reduce remote resolution on T420
- Check CPU usage on T420 (encoding is CPU-intensive on older hardware)

## File Structure

```
t420gpdwin4/
  config.example.sh    # Template for config.sh
  install.sh           # Installation script
  LICENSE              # MIT License
  README.md            # This file
  scripts/
    t420gpdwin4.sh     # Main remote desktop script
    cam-stream.sh      # Camera streaming script
  fish/
    t420gpdwin4.fish   # Fish shell function
```

## License

MIT License - see LICENSE file
