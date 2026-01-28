#!/bin/bash

# Anti-DDoS Monitoring Script for Minecraft
# Author: Antigravity
# Designed for lightweight 24/7 monitoring

CONFIG_FILE="/etc/antiddos/config.conf"

# Load configuration
if [[ -f "$CONFIG_FILE" ]]; then
    source "$CONFIG_FILE"
else
    echo "Configuration file not found at $CONFIG_FILE"
    exit 1
fi

LAST_ALERT=0

log_message() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') - $1" >> "$LOG_FILE"
}

send_alert() {
    local now=$(date +%s)
    if (( now - LAST_ALERT < COOLDOWN )); then
        return
    fi

    local pps=$1
    local mbps=$2
    local conns=$3
    local type=$4
    local severity="NORMAL"
    local color=3447003 # Blue for normal

    # Determine severity and status
    if (( pps > PPS_THRESHOLD * 5 )) || (( conns > CONN_THRESHOLD * 2 )); then
        severity="CRITICAL DDOS"
        color=16711680 # Red
    elif (( pps > PPS_THRESHOLD )) || (( conns > CONN_THRESHOLD )); then
        severity="POTENTIAL ATTACK"
        color=16776960 # Yellow
    fi

    # Identify Top Attacker IP
    local top_ip=$(ss -nt "( dport = :$MC_PORT or sport = :$MC_PORT )" | awk '{print $5}' | cut -d: -f1 | grep -v "Address" | sort | uniq -c | sort -nr | head -n 1 | awk '{print $2}')
    
    local isp="N/A"
    local location="N/A"
    
    if [[ -n "$top_ip" ]]; then
        # Fetch Geo info (using ip-api.com)
        local geo_data=$(curl -s "http://ip-api.com/json/$top_ip?fields=status,message,country,city,isp")
        if [[ $(echo "$geo_data" | jq -r '.status') == "success" ]]; then
            isp=$(echo "$geo_data" | jq -r '.isp')
            location="$(echo "$geo_data" | jq -r '.city'), $(echo "$geo_data" | jq -r '.country')"
        fi
    fi

    local payload=$(cat <<EOF
{
  "username": "Primex Anti-DDoS",
  "avatar_url": "https://i.imgur.com/8N4XGIn.png",
  "embeds": [{
    "title": "🚨 Network Anomaly Detected",
    "description": "The system has detected unusual traffic patterns targeting your Minecraft server.",
    "color": $color,
    "fields": [
      {"name": "Status", "value": "[$severity]", "inline": true},
      {"name": "Interface", "value": "$INTERFACE", "inline": true},
      {"name": "PPS", "value": "$pps", "inline": true},
      {"name": "Bandwidth", "value": "${mbps} Mbps", "inline": true},
      {"name": "Active Connections", "value": "$conns", "inline": true},
      {"name": "Primary Source IP", "value": "$top_ip", "inline": false},
      {"name": "ISP / Provider", "value": "$isp", "inline": true},
      {"name": "Location", "value": "$location", "inline": true}
    ],
    "footer": { "text": "Primex Shield • $(date '+%Y-%m-%d %H:%M:%S')" },
    "thumbnail": { "url": "https://i.imgur.com/Y64k1Wp.png" }
  }]
}
EOF
)

    curl -H "Content-Type: application/json" -X POST -d "$payload" "$WEBHOOK_URL"
    LAST_ALERT=$now
    log_message "ALERT SENT: $severity (PPS: $pps, Mbps: $mbps, IP: $top_ip, ISP: $isp)"
}

send_startup_notification() {
    local payload=$(cat <<EOF
{
  "username": "Primex Anti-DDoS",
  "avatar_url": "https://i.imgur.com/8N4XGIn.png",
  "embeds": [{
    "title": "✅ System Protection Started",
    "description": "Primex Anti-DDoS monitoring is now **Active** and protecting your Minecraft server.",
    "color": 3066993,
    "fields": [
      {"name": "Status", "value": "[ONLINE]", "inline": true},
      {"name": "Interface", "value": "$INTERFACE", "inline": true},
      {"name": "Port", "value": "$MC_PORT", "inline": true},
      {"name": "PPS Threshold", "value": "$PPS_THRESHOLD", "inline": true},
      {"name": "MBPS Threshold", "value": "$MBPS_THRESHOLD", "inline": true},
      {"name": "Conn Threshold", "value": "$CONN_THRESHOLD", "inline": true}
    ],
    "footer": { "text": "Primex Shield • $(date '+%Y-%m-%d %H:%M:%S')" },
    "thumbnail": { "url": "https://i.imgur.com/Y64k1Wp.png" }
  }]
}
EOF
)
    curl -H "Content-Type: application/json" -X POST -d "$payload" "$WEBHOOK_URL"
    log_message "STARTUP: Monitoring initialized and alert sent to Discord."
}

# Initial counters
RX_BYTES_START=$(grep "$INTERFACE" /proc/net/dev | awk '{print $2}')
RX_PACKETS_START=$(grep "$INTERFACE" /proc/net/dev | awk '{print $3}')

log_message "Starting Primex Anti-DDoS Monitoring on interface $INTERFACE..."
send_startup_notification

while true; do
    sleep 1

    # Get new counters
    RX_BYTES_END=$(grep "$INTERFACE" /proc/net/dev | awk '{print $2}')
    RX_PACKETS_END=$(grep "$INTERFACE" /proc/net/dev | awk '{print $3}')

    # Calculate differences
    PPS=$(( RX_PACKETS_END - RX_PACKETS_START ))
    BYTES_DIFF=$(( RX_BYTES_END - RX_BYTES_START ))
    MBPS=$(echo "scale=2; ($BYTES_DIFF * 8) / 1000000" | bc)
    
    # Get connection count on Minecraft port
    CONNS=$(ss -nt "( dport = :$MC_PORT or sport = :$MC_PORT )" | wc -l)
    CONNS=$(( CONNS - 1 )) # Adjust for header

    # Reset start values for next iteration
    RX_BYTES_START=$RX_BYTES_END
    RX_PACKETS_START=$RX_PACKETS_END

    # Check thresholds
    if (( PPS > PPS_THRESHOLD )) || (( $(echo "$MBPS > $MBPS_THRESHOLD" | bc -l) )) || (( CONNS > CONN_THRESHOLD )); then
        send_alert "$PPS" "$MBPS" "$CONNS" "Threshold breached"
    fi

done
