#!/bin/bash

# === НАСТРОЙКИ ===
PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
LOG_LINES=50
SCALE_THRESHOLD=3
SCALE_DOWN_THRESHOLD=2
CHECK_INTERVAL=10
COOLDOWN=60

# === ФУНКЦИИ ===

# Подсчёт запросов в логах
count_requests() {
    cd "$PROJECT_DIR"
    docker compose logs --tail=$LOG_LINES --no-color 2>/dev/null | \
        grep "GET / HTTP" | \
        wc -l
}

# Масштабирование вверх
scale_up() {
    local current_scale=$(docker compose ps -q | wc -l)
    if [ $current_scale -lt 2 ]; then
        echo "[$(date)] Scaling up to 2 containers"
        cd "$PROJECT_DIR"
        docker compose up -d --scale app=2
    fi
}

# Масштабирование вниз
scale_down() {
    local current_scale=$(docker compose ps -q | wc -l)
    if [ $current_scale -gt 1 ]; then
        echo "[$(date)] Scaling down to 1 container"
        cd "$PROJECT_DIR"
        docker compose up -d --scale app=1
    fi
}

# === ОСНОВНОЙ ЦИКЛ ===
echo "[$(date)] Monitor started"

while true; do
    requests=$(count_requests)
    echo "[$(date)] Requests in last $LOG_LINES lines: $requests"
    
    if [ $requests -ge $SCALE_THRESHOLD ]; then
        scale_up
        sleep $COOLDOWN
    elif [ $requests -le $SCALE_DOWN_THRESHOLD ]; then
        scale_down
    fi
    
    sleep $CHECK_INTERVAL
done