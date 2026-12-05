#!/bin/bash

# === НАСТРОЙКИ ===
PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
SCALE_UP_THRESHOLD=5
SCALE_DOWN_THRESHOLD=1
MAX_CONTAINERS=3
MIN_CONTAINERS=1
CHECK_INTERVAL=10

STATE_FILE="/tmp/ny_monitor_last_count"

# === ФУНКЦИИ ===

get_total_requests() {
    cd "$PROJECT_DIR"
    docker compose logs --no-color 2>/dev/null | grep -c "GET / HTTP"
}

get_current_scale() {
    cd "$PROJECT_DIR"
    docker compose ps -q app 2>/dev/null | wc -l
}

# === ОСНОВНОЙ ЦИКЛ ===
echo "[$(date)] Monitor started"

while true; do
    total=$(get_total_requests)
    last=$(cat "$STATE_FILE" 2>/dev/null || echo 0)
    delta=$((total - last))
    echo "$total" > "$STATE_FILE"

    current_scale=$(get_current_scale)
    echo "[$(date)] New requests: $delta | Current scale: $current_scale"

    if [ $delta -ge $SCALE_UP_THRESHOLD ] && [ $current_scale -lt $MAX_CONTAINERS ]; then
        new_scale=$((current_scale + 1))
        echo "[$(date)] Scaling up to $new_scale"
        cd "$PROJECT_DIR"
        docker compose up -d --scale app=$new_scale
    elif [ $delta -le $SCALE_DOWN_THRESHOLD ] && [ $current_scale -gt $MIN_CONTAINERS ]; then
        new_scale=$((current_scale - 1))
        echo "[$(date)] Scaling down to $new_scale"
        cd "$PROJECT_DIR"
        docker compose up -d --scale app=$new_scale
    fi

    sleep $CHECK_INTERVAL
done