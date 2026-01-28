# Primex Anti-DDoS Monitor for Minecraft

A lightweight, 24/7 network monitoring and alerting system for Ubuntu VPS, specifically designed for Minecraft servers.

## Features
- **Zero Resource Spikes**: High-efficiency monitoring via `/proc/net` and `ss`.
- **Advanced Intelligence**: Detects Top Attacker IP, ISP, and Geo-Location.
- **Discord Webhooks**: Rich notifications with severity levels.
- **Systemd Integration**: Runs automatically in the background.

## One-Line Installation
To install this on your Ubuntu VPS, run:
```bash
git clone https://YOUR_GIT_URL_HERE.git primex-anti-ddos && cd primex-anti-ddos && sudo chmod +x install.sh && sudo ./install.sh
```

## Configuration
After installation, edit the config:
```bash
sudo nano /etc/antiddos/config.conf
```
Add your **Discord Webhook** and set your **Network Interface**.

## Management
- **Start**: `sudo systemctl start antiddos`
- **Stop**: `sudo systemctl stop antiddos`
- **Logs**: `tail -f /var/log/antiddos.log`
