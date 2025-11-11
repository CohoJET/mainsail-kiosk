#!/bin/bash

# Mainsail Kiosk Auto-Setup Script
# Run with: bash mainsail-kiosk-setup.sh

set -e

echo "================================================"
echo "Mainsail Kiosk Setup Script"
echo "================================================"
echo ""

# Check if running as root
if [ "$EUID" -eq 0 ]; then 
   echo "ERROR: Please do not run as root/sudo"
   echo "Run as: bash mainsail-kiosk-setup.sh"
   exit 1
fi

CURRENT_USER=$(whoami)
echo "Installing for user: $CURRENT_USER"
echo ""

# Update system
echo ">>> Updating system packages..."
sudo apt update

# Install required packages
echo ""
echo ">>> Installing X server, OpenBox, Chromium, and touch keyboard..."
sudo apt install -y xorg openbox chromium unclutter onboard

# Create kiosk script
echo ""
echo ">>> Creating kiosk launch script..."
sudo tee /usr/local/bin/mainsail-kiosk.sh > /dev/null <<'EOF'
#!/bin/bash

# Disable screen blanking
xset s off
xset s noblank
xset -dpms

# Hide cursor after 0.1 seconds of inactivity
unclutter -idle 0.1 &

# Start virtual keyboard (hidden by default, shows when text input focused)
onboard &

# Wait a moment for everything to load
sleep 2

# Launch Chromium in kiosk mode
chromium \
  --kiosk \
  --noerrdialogs \
  --disable-infobars \
  --disable-session-crashed-bubble \
  --check-for-update-interval=31536000 \
  --start-fullscreen \
  http://localhost
EOF

sudo chmod +x /usr/local/bin/mainsail-kiosk.sh

# Create OpenBox autostart directory and file
echo ""
echo ">>> Configuring OpenBox autostart..."
mkdir -p ~/.config/openbox
cat > ~/.config/openbox/autostart <<'EOF'
/usr/local/bin/mainsail-kiosk.sh &
EOF

# Create systemd service
echo ""
echo ">>> Creating systemd service..."
sudo tee /etc/systemd/system/mainsail-kiosk.service > /dev/null <<EOF
[Unit]
Description=Mainsail Kiosk
After=network.target

[Service]
Type=simple
User=$CURRENT_USER
Environment=DISPLAY=:0
ExecStart=/usr/bin/startx /usr/bin/openbox-session
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF

# Enable service
echo ""
echo ">>> Enabling kiosk service..."
sudo systemctl daemon-reload
sudo systemctl enable mainsail-kiosk.service

echo ""
echo "================================================"
echo "Installation Complete!"
echo "================================================"
echo ""
