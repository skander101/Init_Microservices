# ESPRIT - Architecture Web Distribuée : Eureka + API Gateway

Mini-monorepo : un serveur Eureka, une API Gateway WebFlux, et quatre microservices.
`meeting` et `notification` sont les versions fournies par le professeur (avec Swagger et tests) ; Eureka a été ajouté par-dessus sans modifier leur logique.

## Team members

- Skander Selmi
- `<member 2>`
- `<member 3>`

## État d'avancement

- [x] Eureka Server + enregistrement des services (`candidat`, `job`, `meeting`, `notification`, instances multiples meeting/notification)
- [x] API Gateway Spring Cloud Gateway (WebFlux) avec routage dynamique via Eureka (défaut) et profil statique
- [x] Swagger/OpenAPI sur `candidat` et `job`, agrégé dans la Gateway (`/swagger-ui.html`), serveur pointant sur la Gateway
- [x] Actuator/metrics exposés sur `candidat` et `job` (`/actuator/health`, `/actuator/metrics`)
- [x] Collection Postman : `postman/Atelier_API_Gateway.postman_collection.json`
- [x] Atelier 3 : microservice `candidature` (Eureka + OpenFeign, H2, règles métier, tests, scénarios)
- [x] Atelier RabbitMQ : communication asynchrone `job` (producer) -> `jobQueue` -> `candidat` (consumer), RabbitMQ en Docker
- [ ] Sécurisation Gateway / config centralisée / Docker Compose (à venir)

## Architecture

| Service | Tech | Port | Eureka name |
| --- | --- | --- | --- |
| Eureka server | Spring Boot 3.5 / Spring Cloud 2025.0.0 | 8761 | `eureka` (server, not registered) |
| API Gateway | Spring Cloud Gateway (WebFlux) | 18080 | `gateway` |
| candidat | Spring Boot 3.5 / Spring Cloud 2025.0.0 | 8081 | `CANDIDAT` |
| job | Spring Boot 3.5 / Spring Cloud 2025.0.0 | 8082 | `JOB` |
| candidature | Spring Boot 3.5 / Spring Cloud 2025.0.0 (OpenFeign + H2) | 8085 | `CANDITATURE` |
| meeting | Node.js / Express 5 + Swagger | 8083 (2nd instance: 8093) | `MEETING` |
| notification | Python / FastAPI + Swagger + ReDoc | 8084 (2nd instance: 8094) | `NOTIFICATION` |
| RabbitMQ (Docker) | rabbitmq:3-management | 5672 / 15672 | — |

Dashboard: http://localhost:8761/
Registry (XML): http://localhost:8761/eureka/apps
Gateway: http://localhost:18080/ (Swagger agrégé: http://localhost:18080/swagger-ui.html)

## Prerequisites

- JDK 17+ and Maven
- Node.js 18+ and npm
- Python 3.10+ (a virtual environment is recommended)
- MySQL only for `candidat` and `job`

## Configuration / environment

| Variable | Service | Default | Meaning |
| --- | --- | --- | --- |
| `PORT` | meeting | `8083` | HTTP port and Eureka `instanceId` (`meeting:${PORT}`) |
| `PORT` | notification | `8084` | HTTP port and Eureka `instanceId` (`notification:${PORT}`) |

Eureka server URL: `http://localhost:8761/eureka` (servicePath `/eureka/apps/`).
`meeting` and `notification` have **no database** and need no `.env`; both keep their data in memory (see their `TODO.md` for the CRUD work).
Stopping a service with Ctrl+C / SIGTERM deregisters it from Eureka.

## Run

Start RabbitMQ, then Eureka, then `candidat` (declares `jobQueue`), then `job`, then the rest.

### 0. RabbitMQ (Docker)

```bash
docker compose -f docker-compose.rabbitmq.yml up -d
# UI: http://localhost:15672  (guest / guest)
```

### 1. Eureka server

```bash
cd eureka-server
mvn spring-boot:run
```

### 2. API Gateway (WebFlux)

```bash
cd gateway
mvn spring-boot:run
# profil statique (sans lookup Eureka) : mvn spring-boot:run -Dspring-boot.run.profiles=static
```

Routes (via Gateway `http://localhost:18080`): `/api/candidates/**`, `/api/addresses/**`, `/api/jobs/**`, `/api/categories/**`, `/mic3/candidature/**` (et routes préfixées `/candidat/**`, `/jobs/**`). Docs: `/candidat-docs/v3/api-docs`, `/job-docs/v3/api-docs`, `/candidature-docs/v3/api-docs`.

### 3. meeting (Express)

```bash
cd meeting
npm install
node app.js          # or: npm start (src/server.js)
```

Second instance (same Eureka app `MEETING`, distinct `instanceId: meeting:8093`):

```bash
cd meeting
PORT=8093 node app.js
```

| Method | URL | Response |
| --- | --- | --- |
| GET | http://localhost:8083/api/meetings/hello | `{"message":"hello I'm microservice meeting"}` |
| GET | http://localhost:8083/swagger-ui | Swagger UI |
| GET | http://localhost:8083/v3/api-docs | OpenAPI JSON |

Tests: `cd meeting && npm test`
Professor's source: `meeting/src/` (`app.js`, `server.js`, `config/swagger.js`, routes, controllers).

### 4. notification (FastAPI)

```bash
cd notification
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
PORT=8084 uvicorn main:app --port $PORT
```

`uvicorn app.main:app --port 8084` also works (the root `main.py` just re-exports the professor's `app.main:app`).

Second instance (same Eureka app `NOTIFICATION`, distinct `instanceId: notification:8094`):

```bash
cd notification
source .venv/bin/activate
PORT=8094 uvicorn main:app --port 8094
```

| Method | URL | Response |
| --- | --- | --- |
| GET | http://localhost:8084/api/notifications/hello | `{"message":"hello I'm microservice notification"}` |
| GET | http://localhost:8084/swagger-ui | Swagger UI |
| GET | http://localhost:8084/v3/api-docs | OpenAPI JSON |
| GET | http://localhost:8084/redoc | ReDoc |

Tests: `cd notification && pip install -r requirements-dev.txt && pytest`
Professor's source: `notification/app/` (`main.py`, `schemas.py`, `routers/notification.py`).

### 5. candidat and job (Spring Boot)

Start `candidat` **before** `job` (it declares the `jobQueue`; publishing to a non-existent queue via the default exchange is silently dropped).

```bash
cd candidat
mvn spring-boot:run
```

```bash
cd job
mvn spring-boot:run
```

Both register themselves via `eureka.client.service-url.defaultZone=http://localhost:8761/eureka`. MySQL must be running for `candidat` and `job`.

### 6. candidature (Spring Boot, H2)

```bash
cd candidature
mvn spring-boot:run
```

Uses H2 in-memory DB (no MySQL). Calls `candidat` and `job` via OpenFeign + Eureka (`CANDIDAT`, `JOB`).

| Method | URL | Description |
| --- | --- | --- |
| GET | http://localhost:8085/mic3/candidature/candidat/{id} | Demo: fetch candidate via Feign |
| GET | http://localhost:8085/mic3/candidature/applications | List applications (`?candidateId=&jobId=`) |
| GET | http://localhost:8085/mic3/candidature/applications/{id} | Application enriched (candidate + job) |
| POST | http://localhost:8085/mic3/candidature/applications | Create application (201) |
| PUT | http://localhost:8085/mic3/candidature/applications/{id} | Update motivation/date |
| DELETE | http://localhost:8085/mic3/candidature/applications/{id} | Delete (204) |

## Verify

```bash
# gateway (routage vers les services)
curl http://localhost:18080/api/candidates
curl http://localhost:18080/api/jobs
curl http://localhost:18080/mic3/candidature/applications

# services directs
curl http://localhost:8083/api/meetings/hello
curl http://localhost:8093/api/meetings/hello
curl http://localhost:8084/api/notifications/hello
curl http://localhost:8094/api/notifications/hello

# registre Eureka
curl http://localhost:8761/eureka/apps
```

Le registre doit contenir `GATEWAY`, `CANDIDAT`, `JOB`, `CANDITATURE`, `MEETING`, `NOTIFICATION` (2 instances pour meeting/notification si lancées).

## Atelier RabbitMQ (async)

`job` publie un message texte dans la queue `jobQueue` à chaque création d'offre ; `candidat` le consomme et affiche une notification console.

```bash
# créer une offre (chemin/JSON réels)
curl -i -X POST http://localhost:8082/api/jobs \
  -H 'Content-Type: application/json' \
  -d '{"name":"Java Developer","description":"Spring Boot microservices","available":true,"date":"2026-04-06","categoryId":1}'
```

Sortie attendue (console `job`):
```
Notification envoyée à RabbitMQ : Nouvelle offre disponible : Java Developer
```

Sortie attendue (console `candidat`):
```
===========================
 NOUVELLE NOTIFICATION
===========================
Nouvelle offre disponible : Java Developer
===========================
```

Scénario async (résilience) : arrêter `candidat`, créer une offre -> le message reste `Ready=1` dans la queue (`curl -u guest:guest http://localhost:15672/api/queues/%2F/jobQueue`), redémarrer `candidat` -> message consommé (`Ready=0`) et notification affichée. Script: `scripts/rabbitmq-test.sh`.

Note: publier vers une queue inexistante via l'exchange par défaut supprime le message silencieusement -> démarrer `candidat` en premier (il déclare `jobQueue`).

Captures (placeholders): `docs/rabbitmq-ui-queue.png` (queue + consumer), `docs/rabbitmq-candidat-console.png` (notification).

## Atelier 3 - Candidature (Eureka + OpenFeign)

### Test rapide (direct port 8085)

Prérequis : `eureka-server`, `candidat`, `job`, `candidature` démarrés.

```bash
# 1) Créer un candidat
curl -s -X POST http://localhost:8081/api/candidates \
  -H "Content-Type: application/json" \
  -d '{"firstname":"Badia","lastname":"Abouhdid","email":"badia@example.com"}'

# 2) Créer une catégorie + un job
curl -s -X POST http://localhost:8082/api/categories \
  -H "Content-Type: application/json" \
  -d '{"name":"IT","description":"Tech"}'

curl -s -X POST http://localhost:8082/api/jobs \
  -H "Content-Type: application/json" \
  -d '{"name":"Java Developer","description":"Spring Boot","available":true,"date":"2026-04-06","categoryId":1}'

# 3) Créer une candidature (mic3, port 8085)
curl -i -X POST http://localhost:8085/mic3/candidature/applications \
  -H "Content-Type: application/json" \
  -d '{"candidateId":1,"jobId":1,"motivation":"Motivated candidate","applicationDate":"2026-04-06"}'

# 4) Vérifier le résultat (JSON)
curl -s http://localhost:8085/mic3/candidature/applications
```

### Règles métier (POST /mic3/candidature/applications)
- candidat doit exister (via `CANDIDAT`) sinon 404
- job doit exister (via `JOB`) sinon 404
- `job.available` doit être `true` sinon 409
- pas de doublon (même `candidateId` + `jobId`) sinon 409
- `applicationDate` ne doit pas être dans le futur sinon 400
- `motivation` manquante/vide -> 400

### Codes d'erreur (JSON: `timestamp,status,error,message,path`)
| Cas | Code |
| --- | --- |
| Ressource / candidat / job / application introuvable | 404 |
| Job fermé, doublon candidature | 409 |
| Validation (motivation, date future, payload invalide) | 400 |
| Service dépendant indisponible (Eureka down / service arrêté) | 503 |
| Réponse dépendante non décodable | 502 |

### Scénarios de test
Script: `candidature/test-scenarios.sh` (appels directs `:8085` et via Gateway `:18080`).
1. POST candidature valide -> 201
2. POST doublon (même candidat+job) -> 409
3. Fermer job (`PATCH /api/jobs/{id}/availability?available=false`) puis POST -> 409
4. POST avec `candidateId` inconnu -> 404
5. Arrêter `candidat` puis appeler candidature -> 503
6. Vérifier logs Feign (`logging.level.esprit.canditature.feignClient=DEBUG`)

### Captures (placeholders)
- `docs/atelier3-eureka-dashboard.png` — dashboard Eureka avec `CANDIDAT`, `JOB`, `CANDITATURE`
- `docs/atelier3-post-201.png` — POST candidature 201
- `docs/atelier3-post-409.png` — cas 409 (doublon ou job fermé)

![Eureka dashboard](docs/eureka-dashboard.png)
