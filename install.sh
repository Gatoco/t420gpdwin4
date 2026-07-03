#!/bin/bash
# t420gpdwin4 installation script
# Installs scripts to ~/.local/bin and fish function to ~/.config/fish/functions/

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INSTALL_DIR="${INSTALL_DIR:-$HOME/.local/bin}"
FISH_FUNC_DIR="$HOME/.config/fish/functions"

echo "Installing t420gpdwin4..."

# Create install directory
mkdir -p "$INSTALL_DIR"

# Copy scripts
echo "[1/3] Copying scripts to $INSTALL_DIR..."
cp "$SCRIPT_DIR/scripts/t420gpdwin4.sh" "$INSTALL_DIR/"
cp "$SCRIPT_DIR/scripts/cam-stream.sh" "$INSTALL_DIR/"
chmod +x "$INSTALL_DIR/t420gpdwin4.sh"
chmod +x "$INSTALL_DIR/cam-stream.sh"

# Install fish function
echo "[2/3] Installing fish function..."
mkdir -p "$FISH_FUNC_DIR"
cp "$SCRIPT_DIR/fish/t420gpdwin4.fish" "$FISH_FUNC_DIR/"

# Create config from example if not exists
if [ ! -f "$SCRIPT_DIR/config.sh" ]; then
  echo "[3/3] Creating config from example..."
  cp "$SCRIPT_DIR/config.example.sh" "$SCRIPT_DIR/config.sh"
  echo "    Created config.sh - please edit it with your credentials"
else
  echo "[3/3] Config already exists, skipping"
fi

echo ""
echo "[+] Installation complete!"
echo ""
echo "Next steps:"
echo "  1. Edit $SCRIPT_DIR/config.sh with your credentials"
echo "  2. Run: t420gpdwin4 start"
echo ""
echo "To use from anywhere, add ~/.local/bin to your PATH:"
echo '  echo "export PATH=\$HOME/.local/bin:\$PATH" >> ~/.bashrc'
echo ""
echo "For fish shell, the function is already installed."
