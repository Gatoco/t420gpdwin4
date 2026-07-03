#!/bin/bash
# ThinkPad Camera -> GPD Win 4 virtual webcam
# Streams ThinkPad webcam to GPD as a virtual camera (v4l2loopback)
# Requires: ffmpeg, v4l2loopback on GPD

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -f "$SCRIPT_DIR/config.sh" ]; then
  source "$SCRIPT_DIR/config.sh"
fi

GPD_WIFI="${GPD_WIFI:-192.168.1.17}"
GPD_ETH="${GPD_ETH:-192.168.10.2}"
GPD_USER="${GPD_USER:-iwakura}"
GPD_PASS="${GPD_PASS:-}"
CAM_PORT="${CAM_PORT:-8888}"
GPD_VIDEO="${GPD_VIDEO:-/dev/video10}"
THINKPAD_VIDEO="${THINKPAD_VIDEO:-/dev/video0}"
RES="${RES:-640x480}"
FPS="${FPS:-30}"

SSH="sshpass -p '$GPD_PASS' ssh -o StrictHostKeyChecking=no $GPD_USER@$GPD_WIFI"

start() {
  echo "[*] Loading v4l2loopback on GPD..."
  eval "$SSH sudo modprobe -r v4l2loopback 2>/dev/null || true"
  eval "$SSH sudo modprobe v4l2loopback exclusive_caps=1 card_label='ThinkPad Camera' video_nr=10"

  echo "[*] Installing receiver on GPD..."
  eval "$SSH 'cat > /tmp/cam-wrapper.sh << \"WRAPEOF\"
#!/bin/bash
while true; do
  ffmpeg -f mjpeg -listen 1 -i tcp://0.0.0.0:'$CAM_PORT' -f v4l2 -pix_fmt yuyv422 '$GPD_VIDEO' 2>/tmp/cam-ff.log
  sleep 1
done
WRAPEOF
chmod +x /tmp/cam-wrapper.sh'"

  eval "$SSH 'cat > ~/.config/systemd/user/cam-recv.service << \"SERVICEEOF\"
[Unit]
Description=ThinkPad Camera Receiver
After=network.target

[Service]
ExecStart=/tmp/cam-wrapper.sh
Restart=always
RestartSec=2

[Install]
WantedBy=default.target
SERVICEEOF
systemctl --user daemon-reload
systemctl --user enable cam-recv 2>/dev/null || true
systemctl --user start cam-recv'"

  sleep 2

  echo "[*] Starting sender on ThinkPad..."
  nohup ffmpeg -f v4l2 -input_format mjpeg -video_size $RES -framerate $FPS \
    -i $THINKPAD_VIDEO -c:v copy -f mjpeg "tcp://$GPD_WIFI:$CAM_PORT" \
    > /tmp/cam-send.log 2>&1 &

  echo "[*] Stream started. PID: $!"
  echo "[*] On GPD, use $GPD_VIDEO as camera (OBS, Discord, Zoom, etc.)"
}

stop() {
  echo "[*] Stopping sender on ThinkPad..."
  pkill -f "ffmpeg.*tcp://$GPD_WIFI:$CAM_PORT" 2>/dev/null || true

  echo "[*] Stopping receiver on GPD..."
  eval "$SSH systemctl --user stop cam-recv 2>/dev/null || true"

  echo "[*] Stream stopped."
}

status() {
  echo "=== ThinkPad (sender) ==="
  ps aux | grep "ffmpeg.*tcp://$GPD_WIFI:$CAM_PORT" | grep -v grep || echo "  [stopped]"

  echo "=== GPD Win 4 (receiver) ==="
  eval "$SSH ps aux | grep 'ffmpeg.*video10' | grep -v grep" || echo "  [stopped]"
  eval "$SSH ss -tlnp | grep $CAM_PORT" || echo "  [port $CAM_PORT not listening]"
  eval "$SSH ls $GPD_VIDEO 2>/dev/null" || echo "  [$GPD_VIDEO does not exist]"
}

case "${1:-start}" in
  start)   start ;;
  stop)    stop ;;
  status)  status ;;
  restart) stop; sleep 1; start ;;
  *) echo "Usage: $0 [start|stop|status|restart]" ;;
esac
