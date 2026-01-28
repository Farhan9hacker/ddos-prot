#!/bin/bash

# Primex Anti-DDoS Installation Script
# Run this as root: sudo ./install.sh

if [[ $EUID -ne 0 ]]; then
   echo "This script must be run as root (sudo)" 
   exit 1
fi

echo "--- Primex Anti-DDoS Monitor Installation ---"

# Step 1: Install Dependencies
echo "[1/5] Checking dependencies..."
apt-get update &>/dev/null
apt-get install -y bc curl jq iproute2 &>/dev/null

# Step 2: Create directories and move files
echo "[2/5] Setting up directories and files..."
mkdir -p /etc/antiddos
cp monitor.sh /usr/local/bin/antiddos-monitor.sh
chmod +x /usr/local/bin/antiddos-monitor.sh

if [[ ! -f /etc/antiddos/config.conf ]]; then
    cp config.conf /etc/antiddos/config.conf
    echo "Created default config at /etc/antiddos/config.conf"
else
    echo "Config already exists at /etc/antiddos/config.conf, skipping copy."
fi

# Step 3: Setup logs
touch /var/log/antiddos.log
chmod 644 /var/log/antiddos.log

# Step 4: Setup systemd service
echo "[3/5] Installing systemd service..."
cp antiddos.service /etc/systemd/system/antiddos.service
systemctl daemon-reload
systemctl enable antiddos

# Step 5: Finish
echo "[4/5] Done!"
echo "--- Installation Complete ---"
echo ""
echo "IMPORTANT NEXT STEPS:"
echo "1. Edit /etc/antiddos/config.conf and add your Discord Webhook URL."
echo "2. Check your network interface with 'ip link' and update it in the config if it's not 'eth0'."
echo "3. Start the service with: sudo systemctl start antiddos"
echo "4. Monitor logs with: tail -f /var/log/antiddos.log"
echo ""
echo "The script will now monitor your Minecraft server (Port 25565) 24/7!"
