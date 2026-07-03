# T420 GPD Win 4 Configuration
# Copy this file to config.sh and edit with your values

# GPD Win 4 IP (WiFi - for SSH connection)
GPD_WIFI="${GPD_WIFI:-192.168.1.17}"

# GPD Win 4 IP (Ethernet - direct cable, preferred for low latency)
GPD_ETH="${GPD_ETH:-192.168.10.2}"

# ThinkPad T420 IP (Ethernet - direct cable)
T420_ETH="${T420_ETH:-192.168.10.1}"

# GPD Win 4 SSH user
GPD_USER="${GPD_USER:-iwakura}"

# GPD Win 4 SSH password
GPD_PASS="${GPD_PASS:-}"

# Xpra server port (default 14501)
XPRA_PORT="${XPRA_PORT:-14501}"

# Window title for the remote desktop on GPD
TITLE="${TITLE:-ThinkPad T420}"

# Camera stream port (for cam-stream.sh)
CAM_PORT="${CAM_PORT:-8888}"
