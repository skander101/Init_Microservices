#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
NETWORK="ms-net"

SERVICES=(
  eureka-server
  candidat
  job
  candidature
  gateway
  meeting
  notification
)

ALL_CONTAINERS=(
  rabbitmq
  mysql-ms
  eureka-server
  candidat
  job
  candidature
  gateway
  meeting
  notification
)

usage() {
  echo "Usage: $0 {start|stop|status|logs [service]|build}"
}

ensure_network() {
  if ! docker network inspect "$NETWORK" >/dev/null 2>&1; then
    echo "creating network $NETWORK..."
    docker network create "$NETWORK" >/dev/null
  fi
}

container_exists() {
  docker container inspect "$1" >/dev/null 2>&1
}

is_running() {
  [[ "$(docker inspect -f '{{.State.Running}}' "$1" 2>/dev/null || echo false)" == "true" ]]
}

ensure_container() {
  local name="$1"
  shift
  if is_running "$name"; then
    echo "  $name already running"
    return 0
  fi
  if container_exists "$name"; then
    echo "  starting existing container $name..."
    docker start "$name" >/dev/null
  else
    echo "  creating & starting $name..."
    docker run -d --name "$name" --network "$NETWORK" "$@" >/dev/null
  fi
}

wait_http() {
  local name="$1" url="$2" tries="${3:-30}"
  for _ in $(seq 1 "$tries"); do
    if curl -sf "$url" >/dev/null 2>&1; then
      echo "  $name ready: $url"
      return 0
    fi
    sleep 2
  done
  echo "  $name not ready after wait: $url (continuing)" >&2
  return 0
}

wait_mysql() {
  local tries="${1:-30}"
  for _ in $(seq 1 "$tries"); do
    if docker exec mysql-ms mysqladmin ping -h localhost --silent >/dev/null 2>&1; then
      echo "  mysql-ms ready"
      return 0
    fi
    sleep 2
  done
  echo "  mysql-ms not ready after wait (continuing)" >&2
  return 0
}

build_all() {
  for name in "${SERVICES[@]}"; do
    echo "building $name:v1.0..."
    docker build -t "$name:v1.0" "$ROOT/$name"
  done
}

start_all() {
  ensure_network

  echo "== infra (docker) =="
  ensure_container rabbitmq \
    -p 5672:5672 -p 15672:15672 \
    -e RABBITMQ_DEFAULT_USER=guest \
    -e RABBITMQ_DEFAULT_PASS=guest \
    -v eureka-lab_rabbitmq_data:/var/lib/rabbitmq \
    rabbitmq:3-management

  ensure_container mysql-ms \
    -p 3307:3306 \
    -e MYSQL_ALLOW_EMPTY_PASSWORD=yes \
    mysql:8.0
  wait_mysql 30

  echo "== eureka =="
  ensure_container eureka-server \
    -p 8761:8761 \
    eureka-server:v1.0
  wait_http eureka-server http://localhost:8761/actuator/health 30

  echo "== microservices =="
  ensure_container candidat \
    -p 8081:8081 \
    -e EUREKA_CLIENT_SERVICEURL_DEFAULTZONE=http://eureka-server:8761/eureka \
    -e "SPRING_DATASOURCE_URL=jdbc:mysql://mysql-ms:3306/candidat?createDatabaseIfNotExist=true&useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=UTC" \
    -e SPRING_DATASOURCE_USERNAME=root \
    -e SPRING_DATASOURCE_PASSWORD= \
    -e SPRING_RABBITMQ_HOST=rabbitmq \
    candidat:v1.0

  ensure_container job \
    -p 8082:8082 \
    -e EUREKA_CLIENT_SERVICEURL_DEFAULTZONE=http://eureka-server:8761/eureka \
    -e "SPRING_DATASOURCE_URL=jdbc:mysql://mysql-ms:3306/jobs?createDatabaseIfNotExist=true&useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=UTC" \
    -e SPRING_DATASOURCE_USERNAME=root \
    -e SPRING_DATASOURCE_PASSWORD= \
    -e SPRING_RABBITMQ_HOST=rabbitmq \
    job:v1.0

  ensure_container candidature \
    -p 8085:8085 \
    -e EUREKA_CLIENT_SERVICEURL_DEFAULTZONE=http://eureka-server:8761/eureka \
    candidature:v1.0

  ensure_container gateway \
    -p 18080:18080 \
    -e EUREKA_CLIENT_SERVICEURL_DEFAULTZONE=http://eureka-server:8761/eureka \
    gateway:v1.0

  ensure_container meeting \
    -p 8083:8083 \
    meeting:v1.0

  ensure_container notification \
    -p 8084:8084 \
    -e EUREKA_SERVER=http://eureka-server:8761/eureka \
    -e INSTANCE_HOST=notification \
    notification:v1.0

  echo "== status =="
  status_all
}

stop_all() {
  for name in gateway candidature job candidat meeting notification eureka-server mysql-ms rabbitmq; do
    if is_running "$name"; then
      echo "stopping $name..."
      docker stop "$name" >/dev/null
    fi
  done
  echo "stopped."
}

status_all() {
  for name in "${ALL_CONTAINERS[@]}"; do
    if is_running "$name"; then
      printf "  %-14s running\n" "$name"
    elif container_exists "$name"; then
      printf "  %-14s stopped\n" "$name"
    else
      printf "  %-14s not created\n" "$name"
    fi
  done
}

logs_all() {
  local name="${2:-}"
  if [[ -n "$name" ]]; then
    docker logs -f --tail 80 "$name"
  else
    for c in "${ALL_CONTAINERS[@]}"; do
      if container_exists "$c"; then
        echo "=== $c ==="
        docker logs --tail 20 "$c" 2>&1 || true
      fi
    done
  fi
}

case "${1:-}" in
  start) start_all ;;
  stop) stop_all ;;
  status) status_all ;;
  logs) logs_all "$@" ;;
  build) build_all ;;
  *) usage; exit 1 ;;
esac
