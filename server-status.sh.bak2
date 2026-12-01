#!/bin/bash
set -e

# === LOAD CONFIG ===
set -a
source "$(dirname "$0")/config.env"
set +a

HOSTNAME=${SERVER_NAME:-$(hostname)}

# === CPU (metodo corretto - due campioni) ===
CPU_USAGE=$(top -bn2 -d 0.5 | grep "Cpu(s)" | tail -1 | awk '{print 100 - $8}')
CPU_USAGE=$(printf "%.1f" "$CPU_USAGE")

# === RAM ===
RAM_USAGE=$(free | awk '/Mem:/ { printf "%.1f", $3/$2*100 }')

# === DISK ===
DISK_USAGE=$(df -h / | awk 'NR==2 {print $5}')

# === DOCKER ===
if command -v docker &>/dev/null; then
  RUNNING_COUNT=$(docker ps -q | wc -l)
  STOPPED_COUNT=$(docker ps -a --filter status=exited -q | wc -l)

  RUNNING_NAMES=$(docker ps --format '{{.Names}}' | LC_ALL=C sort -f | sed 's/^/🔹 /')
  STOPPED_NAMES=$(docker ps -a --filter status=exited --format '{{.Names}}' | LC_ALL=C sort -f | sed 's/^/🔸 /')

  [ -z "$RUNNING_NAMES" ] && RUNNING_NAMES="(nessuno)"
  [ -z "$STOPPED_NAMES" ] && STOPPED_NAMES="(nessuno)"
else
  RUNNING_COUNT="N/A"
  STOPPED_COUNT="N/A"
  RUNNING_NAMES="Docker non installato"
  STOPPED_NAMES="Docker non installato"
fi

# === MESSAGE (HTML) ===
MESSAGE="<b>🖥 Server:</b> $HOSTNAME

<b>🧠 CPU:</b> $CPU_USAGE%
<b>🧮 RAM:</b> $RAM_USAGE%
<b>💾 Disco:</b> $DISK_USAGE

<b>🐳 Docker</b>
▶️ <b>Attivi:</b> $RUNNING_COUNT
$RUNNING_NAMES

⏹ <b>Fermi:</b> $STOPPED_COUNT
$STOPPED_NAMES
"

# === SEND ===
curl -s -X POST "https://api.telegram.org/bot${BOT_TOKEN}/sendMessage" \
  -d chat_id="$CHAT_ID" \
  -d parse_mode="HTML" \
  -d text="$MESSAGE"
