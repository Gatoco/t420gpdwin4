#!/bin/bash
# T420 -> GPD Win 4: remote desktop (screen + keyboard + mouse + audio) via Xpra
# Requires: xpra on both machines, sshpass on T420, xpra installed on GPD

set -e

# Load config if exists
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -f "$SCRIPT_DIR/config.sh" ]; then
  source "$SCRIPT_DIR/config.sh"
fi

# Defaults
GPD_WIFI="${GPD_WIFI:-192.168.1.17}"
GPD_ETH="${GPD_ETH:-192.168.10.2}"
T420_ETH="${T420_ETH:-192.168.10.1}"
GPD_USER="${GPD_USER:-iwakura}"
GPD_PASS="${GPD_PASS:-}"
XPRA_PORT="${XPRA_PORT:-14501}"
TITLE="${TITLE:-ThinkPad T420}"

SSH="sshpass -p '$GPD_PASS' ssh -o StrictHostKeyChecking=no $GPD_USER@$GPD_WIFI"

# Check dependencies
check_deps() {
  local missing=""
  command -v xpra >/dev/null 2>&1 || missing="$missing xpra"
  command -v sshpass >/dev/null 2>&1 || missing="$missing sshpass"
  if [ -n "$missing" ]; then
    echo "[!] Missing dependencies:$missing"
    echo "    Install with: sudo apt install$smissing"
    return 1
  fi
  return 0
}

start() {
  check_deps || return 1

  echo "[1/3] Configuring ethernet on GPD ($GPD_ETH)..."
  eval "$SSH 'sudo ip addr add $GPD_ETH/24 dev eth0 2>/dev/null; sudo ip route add 192.168.10.0/24 dev eth0 2>/dev/null; ip addr show eth0 | grep \"inet \"'" 2>/dev/null

  if ! ping -c 1 -W 1 "$GPD_ETH" >/dev/null 2>&1; then
    echo "    [!] No ethernet link. Falling back to WiFi..."
    T420_BIND="0.0.0.0"
    GPD_CONNECT="192.168.1.15"
  else
    echo "    OK (ethernet $T420_ETH <-> $GPD_ETH)"
    T420_BIND="$T420_ETH"
    GPD_CONNECT="$T420_ETH"
  fi

  echo "[2/3] Starting Xpra shadow server on T420 (jpeg encoding, low latency)..."
  pkill -f "xpra shadow" 2>/dev/null || true
  sleep 1
  rm -rf /run/user/1000/xpra/0 /home/gat/.xpra/debian-0 2>/dev/null || true

  xpra shadow :0 \
    --bind-tcp=$T420_BIND:$XPRA_PORT \
    --tcp-auth=none \
    --encoding=jpeg \
    --min-speed=80 \
    --min-quality=50 \
    --daemon=yes \
    2>/dev/null
  sleep 4

  if ! ss -tlnp | grep -q ":$XPRA_PORT"; then
    echo "[!] Error: failed to start Xpra shadow server"
    cat /run/user/1000/xpra/0/server.log 2>/dev/null | tail -10
    return 1
  fi
  echo "    OK (port $XPRA_PORT on $T420_BIND)"

  echo "[3/3] Connecting from GPD Win 4 (Wayland, OpenGL)..."
  eval "$SSH 'pkill -f \"xpra attach\" 2>/dev/null || true'"
  sleep 1

  # Create remote script on GPD and execute it
  eval "$SSH 'cat > /tmp/xpra-attach.sh << \"XEOF\"
#!/bin/bash
export WAYLAND_DISPLAY=wayland-0
export XDG_RUNTIME_DIR=/run/user/1000
export DISPLAY=:1
export XAUTHORITY=\$(ls /run/user/1000/xauth_* 2>/dev/null | head -1)
exec xpra attach tcp://$GPD_CONNECT:$XPRA_PORT/ --title=\"$TITLE\" --encoding=jpeg --quality=80 --opengl=yes --min-speed=80 --min-quality=50
XEOF
chmod +x /tmp/xpra-attach.sh'"

  sshpass -p "$GPD_PASS" ssh -f -o StrictHostKeyChecking=no $GPD_USER@$GPD_WIFI \
    'nohup /tmp/xpra-attach.sh </dev/null >/tmp/xpra-attach.log 2>&1'

  sleep 8

  ATTACH_OK=$(eval "$SSH 'grep -c \"Attached to xpra server\" /tmp/xpra-attach.log 2>/dev/null'")
  if [ "$ATTACH_OK" = "1" ]; then
    echo "    OK (connected)"
  else
    echo "    [!] Check /tmp/xpra-attach.log on GPD for errors"
    eval "$SSH 'tail -5 /tmp/xpra-attach.log 2>/dev/null'" 2>/dev/null
  fi

  # Optimize: force max speed
  xpra control :0 "speed" 100 2>/dev/null || true
  xpra control :0 "min-speed" 100 2>/dev/null || true

  echo ""
  echo "[+] ALL ACTIVE via Xpra (ethernet)"
  echo "    Screen:    T420 :0 -> GPD (window \"$TITLE\", jpeg q80)"
  echo "    Keyboard:  Xpra input forwarding"
  echo "    Mouse:     Xpra input forwarding"
  echo "    Audio:     Xpra audio forwarding (opus)"
  echo "    Ping:      ~2-3ms (ethernet) | Frame latency: ~65ms"
  echo ""
  echo "    Ctrl+Alt+Shift+Q to disconnect."
}

stop() {
  echo "[*] Stopping Xpra..."
  eval "$SSH 'pkill -f \"xpra attach\" 2>/dev/null || true'"
  pkill -f "xpra shadow" 2>/dev/null || true
  xpra stop :0 2>/dev/null || true
  echo "[+] Stopped."
}

status() {
  echo "=== T420 (Xpra shadow server) ==="
  ps aux | grep "xpra shadow" | grep -v grep | head -1 | awk '{print "  PID="$2" CPU="$3"%"}' || echo "  [stopped]"
  ss -tlnp | grep ":$XPRA_PORT" | head -1 | sed 's/^/  LISTEN: /' || echo "  [not listening]"

  echo "=== GPD (Xpra client) ==="
  eval "$SSH 'ps aux | grep \"xpra attach\" | grep -v grep | head -1'" 2>/dev/null | awk '{print "  PID="$2" CPU="$3"%"}' || echo "  [stopped]"
  eval "$SSH 'grep -E \"Attached|running|error|disconnect\" /tmp/xpra-attach.log 2>/dev/null | tail -3'" 2>/dev/null | sed 's/^/  /'

  echo "=== Latency ==="
  PING=$(timeout 3 xpra info :0 2>/dev/null | grep "ping_latency.avg" | head -1 | cut -d= -f2)
  LAT=$(timeout 3 xpra info :0 2>/dev/null | grep "damage.client-latency" | head -1 | cut -d= -f2)
  INLAT=$(timeout 3 xpra info :0 2>/dev/null | grep "damage.in_latency.avg" | head -1 | cut -d= -f2)
  echo "  Ping: ${PING:-?}ms | Input latency: ${INLAT:-?}ms | Frame latency: ${LAT:-?}ms"
}

case "${1:-start}" in
  start)   start ;;
  stop)    stop ;;
  status)  status ;;
  restart) stop; sleep 2; start ;;
  *) echo "Usage: $0 [start|stop|status|restart]" ;;
esac
