#!/usr/bin/env bash
# Atelier RabbitMQ - async job notification test
# Prereqs: docker compose -f docker-compose.rabbitmq.yml up -d
#          start eureka, then candidat (declares jobQueue), then job
set -euo pipefail

JOB_URL=${JOB_URL:-http://localhost:8082}

echo "== 1) Create a job on job service (real path/body) =="
curl -i -X POST "$JOB_URL/api/jobs" \
  -H 'Content-Type: application/json' \
  -d '{"name":"Java Developer","description":"Spring Boot microservices","available":true,"date":"2026-04-06","categoryId":1}'

echo
echo "Expected on job console:  Notification envoyée à RabbitMQ : Nouvelle offre disponible : Java Developer"
echo "Expected on candidat console:"
echo "==========================="
echo " NOUVELLE NOTIFICATION"
echo "==========================="
echo "Nouvelle offre disponible : Java Developer"
echo "==========================="

echo
echo "== 2) Async scenario (manual steps) =="
cat <<'STEPS'
1. Stop candidat (Ctrl+C) but keep job + RabbitMQ running.
2. Create a job:
   curl -i -X POST http://localhost:8082/api/jobs \
     -H 'Content-Type: application/json' \
     -d '{"name":"DevOps Engineer","description":"CI/CD","available":true,"date":"2026-04-06","categoryId":1}'
3. Check queue (message stays Ready=1 because no consumer):
   curl -u guest:guest http://localhost:15672/api/queues/%2F/jobQueue
4. Restart candidat:
   cd candidat && mvn spring-boot:run
5. Observe: message consumed (Ready=0) and notification printed in candidat console.
STEPS
