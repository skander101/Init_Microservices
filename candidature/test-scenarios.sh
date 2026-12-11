#!/usr/bin/env bash
# Atelier 3 - candidature microservice test scenarios (requires Eureka + candidat + job + candidature [+ gateway] running)
set -euo pipefail

GATEWAY=${GATEWAY:-http://localhost:18080}
DIRECT=${DIRECT:-http://localhost:8085}
CANDIDAT=${CANDIDAT:-http://localhost:8081}
JOB=${JOB:-http://localhost:8082}

echo "== 0) Setup: create a candidate and a job (direct services) =="
CANDIDATE=$(curl -s -X POST "$CANDIDAT/api/candidates" -H 'Content-Type: application/json' \
  -d '{"firstname":"Badia","lastname":"Abouhdid","email":"badia.demo@example.com"}')
echo "$CANDIDATE"
CANDIDATE_ID=$(echo "$CANDIDATE" | python3 -c 'import sys,json; print(json.load(sys.stdin)["id"])')

JOB_RESP=$(curl -s -X POST "$JOB/api/jobs" -H 'Content-Type: application/json' \
  -d '{"name":"Java Developer","description":"Spring Boot","available":true,"date":"2026-04-06"}')
echo "$JOB_RESP"
JOB_ID=$(echo "$JOB_RESP" | python3 -c 'import sys,json; print(json.load(sys.stdin)["id"])')

echo
echo "== 1) POST application -> 201 Created (via gateway) =="
curl -i -X POST "$GATEWAY/mic3/candidature/applications" -H 'Content-Type: application/json' \
  -d "{\"candidateId\":$CANDIDATE_ID,\"jobId\":$JOB_ID,\"motivation\":\"Motivated candidate\",\"applicationDate\":\"2026-04-06\"}"

echo
echo "== 2) Duplicate application (same candidate+job) -> 409 =="
curl -i -X POST "$GATEWAY/mic3/candidature/applications" -H 'Content-Type: application/json' \
  -d "{\"candidateId\":$CANDIDATE_ID,\"jobId\":$JOB_ID,\"motivation\":\"Duplicate\",\"applicationDate\":\"2026-04-06\"}"

echo
echo "== 3) Close job then apply -> 409 =="
curl -i -X PATCH "$JOB/api/jobs/$JOB_ID/availability?available=false"
curl -i -X POST "$GATEWAY/mic3/candidature/applications" -H 'Content-Type: application/json' \
  -d "{\"candidateId\":$CANDIDATE_ID,\"jobId\":$JOB_ID,\"motivation\":\"Closed job\",\"applicationDate\":\"2026-04-06\"}"

echo
echo "== 4) Unknown candidateId -> 404 =="
curl -i -X POST "$GATEWAY/mic3/candidature/applications" -H 'Content-Type: application/json' \
  -d "{\"candidateId\":999999,\"jobId\":$JOB_ID,\"motivation\":\"Unknown candidate\",\"applicationDate\":\"2026-04-06\"}"

echo
echo "== 5) Stop candidat service, then call candidature -> 503 =="
echo "Manual step: stop the candidat service (Ctrl+C), then run:"
echo "curl -i $GATEWAY/mic3/candidature/candidat/$CANDIDATE_ID"
echo "curl -i $DIRECT/mic3/candidature/candidat/$CANDIDATE_ID"

echo
echo "== 6) Feign logs =="
echo "Check candidature console for DEBUG logs (logging.level.esprit.canditature.feignClient=DEBUG)."

echo
echo "== Direct (no gateway) equivalents =="
echo "curl -i -X POST $DIRECT/mic3/candidature/applications -H 'Content-Type: application/json' -d '{\"candidateId\":$CANDIDATE_ID,\"jobId\":$JOB_ID,\"motivation\":\"Direct\",\"applicationDate\":\"2026-04-06\"}'"
echo "curl -i $DIRECT/mic3/candidature/applications"
