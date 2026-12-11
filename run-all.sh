#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_DIR="$ROOT/.logs"
PID_DIR="$ROOT/.pids"
mkdir -p "$LOG_DIR" "$PID_DIR"

usage() {
  echo "Usage: $0 {start|stop|status|logs}"
}

is_running() {
  local name="$1" pidfile="$PID_DIR/$name.pid"
  [[ -f "$pidfile" ]] && kill -0 "$(cat "$pidfile")" 2>/dev/null
}

start_one() {
  local name="$1"; shift
  if is_running "$name"; then
    echo "$name already running (pid $(cat "$PID_DIR/$name.pid"))"
    return 0
  fi
  echo "starting $name..."
  (
    cd "$ROOT"
    nohup "$@" >"$LOG_DIR/$name.log" 2>&1 &
    echo $! >"$PID_DIR/$name.pid"
  )
  sleep 1
  if is_running "$name"; then
    echo "  $name pid $(cat "$PID_DIR/$name.pid")"
  else
    echo "  $name FAILED (see $LOG_DIR/$name.log)" >&2
    return 1
  fi
}

wait_http() {
  local name="$1" url="$2" tries="${3:-30}"
  for i in $(seq 1 "$tries"); do
    if curl -sf "$url" >/dev/null 2>&1; then
      echo "  $name ready: $url"
      return 0
    fi
    sleep 2
  done
  echo "  $name not ready after wait: $url (continuing)" >&2
  return 0
}

start_all() {
  echo "== deps (docker) =="
  if command -v docker >/dev/null 2>&1; then
    docker compose -f "$ROOT/docker-compose.rabbitmq.yml" up -d || echo "  rabbitmq compose skipped (docker error)"
  else
    echo "  docker not found; skipping rabbitmq"
  fi

  echo "== eureka =="
  start_one eureka-server java -jar "$ROOT/eureka-server/target/eureka-server-0.0.1-SNAPSHOT.jar"
  wait_http eureka-server http://localhost:8761/actuator/health 30

  echo "== core services =="
  start_one candidat java -jar "$ROOT/candidat/target/microservice_candidat-0.0.1-SNAPSHOT.jar"
  start_one job java -jar "$ROOT/job/target/microservice_job-0.0.1-SNAPSHOT.jar"
  start_one candidature java -jar "$ROOT/candidature/target/canditature-0.0.1-SNAPSHOT.jar"
  start_one gateway java -jar "$ROOT/gateway/target/gateway-0.0.1-SNAPSHOT.jar"

  echo "== node/python services =="
  if command -v npm >/dev/null 2>&1; then
    if [ ! -d "$ROOT/meeting/node_modules" ]; then
      echo "  installing meeting deps..."
      (cd "$ROOT/meeting" && npm ci --omit=dev >/dev/null 2>&1 || npm install --omit=dev >/dev/null 2>&1) || true
    fi
    start_one meeting bash -lc "cd '$ROOT/meeting' && PORT=8083 node src/server.js"
  else
    echo "  npm not found; skipping meeting"
  fi

  if [ -x "$ROOT/notification/.venv/bin/uvicorn" ]; then
    start_one notification bash -lc "cd '$ROOT/notification' && PORT=8084 .venv/bin/uvicorn app.main:app --host 0.0.0.0 --port 8084"
  elif command -v uvicorn >/dev/null 2>&1; then
    start_one notification bash -lc "cd '$ROOT/notification' && PORT=8084 uvicorn app.main:app --host 0.0.0.0 --port 8084"
  elif python3 -c "import uvicorn" >/dev/null 2>&1; then
    start_one notification bash -lc "cd '$ROOT/notification' && PORT=8084 python3 -m uvicorn app.main:app --host 0.0.0.0 --port 8084"
  else
    echo "  notification: uvicorn not found, creating .venv and installing deps..."
    if (cd "$ROOT/notification" && python3 -m venv .venv && .venv/bin/pip install -r requirements.txt >"$LOG_DIR/notification-install.log" 2>&1); then
      start_one notification bash -lc "cd '$ROOT/notification' && PORT=8084 .venv/bin/uvicorn app.main:app --host 0.0.0.0 --port 8084"
    else
      echo "  notification skipped (see $LOG_DIR/notification-install.log)"
    fi
  fi

  echo "== status =="
  status_all
  echo
  echo "Logs: $LOG_DIR/<service>.log   Stop: $0 stop"
}

stop_one() {
  local name="$1" pidfile="$PID_DIR/$name.pid"
  if is_running "$name"; then
    local pid
    pid="$(cat "$pidfile")"
    echo "stopping $name (pid $pid)..."
    kill "$pid" 2>/dev/null || true
    for i in $(seq 1 10); do
      kill -0 "$pid" 2>/dev/null || break
      sleep 1
    done
    kill -0 "$pid" 2>/dev/null && kill -9 "$pid" 2>/dev/null || true
  fi
  rm -f "$pidfile"
}

stop_all() {
  for name in gateway candidature job candidat meeting notification eureka-server; do
    stop_one "$name"
  done
  if command -v docker >/dev/null 2>&1; then
    docker compose -f "$ROOT/docker-compose.rabbitmq.yml" down >/dev/null 2>&1 || true
  fi
  echo "stopped."
}

status_all() {
  for name in eureka-server candidat job candidature gateway meeting notification; do
    if is_running "$name"; then
      printf "  %-14s running (pid %s)\n" "$name" "$(cat "$PID_DIR/$name.pid")"
    else
      printf "  %-14s stopped\n" "$name"
    fi
  done
}

logs_all() {
  local name="${2:-}"
  if [[ -n "$name" ]]; then
    tail -n 80 -f "$LOG_DIR/$name.log"
  else
    tail -n 40 "$LOG_DIR"/*.log 2>/dev/null || echo "no logs yet"
  fi
}

case "${1:-}" in
  start) start_all ;;
  stop) stop_all ;;
  status) status_all ;;
  logs) logs_all "$@" ;;
  *) usage; exit 1 ;;
esac
