EOF'
#!/bin/bash
set -e

# === LOAD CONFIG ===
set -a
source "$(dirname "$0")/config.env"
set +a

HOSTNAME=${SERVER_NAME:-$(hostname)}

# === CPU (metodo più preciso - /proc/stat) ===
read_cpu() {
  awk '/^cpu / {print $2+$3+$4+$5+$6+$7+$8+$9, $5+$6}' /proc/stat
}

read total1 idle1 < <(read_cpu)
sleep 1
read total2 idle2 < <(read_cpu)

diff_total=$((total2 - total1))
diff_idle=$((idle2 - idle1))

if [ "$diff_total" -eq 0 ]; then
  CPU_USAGE="0.0"
else
  CPU_USAGE=$(awk -v t="$diff_total" -v i="$diff_idle" 'BEGIN { printf "%.1f", (t - i) * 100 / t }')
fi

# === RAM ===
RAM_USAGE=$(free | awk '/Mem:/ { printf "%.1f", $3/$2*100 }')

# === DISK ===
DISK_USAGE=$(df -h / | awk 'NR==2 {print $5}')

# === UPTIME (in italiano) ===
UPTIME=$(uptime -p | sed -e 's/up //' \
  -e 's/ years/ anni/g' \
  -e 's/ year/ anno/g' \
  -e 's/ months/ mesi/g' \
  -e 's/ month/ mese/g' \
  -e 's/ weeks/ settimane/g' \
  -e 's/ week/ settimana/g' \
  -e 's/ days/ giorni/g' \
  -e 's/ day/ giorno/g' \
  -e 's/ hours/ ore/g' \
  -e 's/ hour/ ora/g' \
  -e 's/ minutes/ minuti/g' \
  -e 's/ minute/ minuto/g')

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
<b>⏱ Uptime:</b> $UPTIME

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
