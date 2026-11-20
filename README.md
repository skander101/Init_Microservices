# ESPRIT - Architecture Web Distribuée : Eureka Service Discovery

Mini-monorepo : un serveur Eureka et quatre microservices qui s'y enregistrent.
Les versions `meeting` et `notification` sont celles fournies par le professeur (avec Swagger et tests) ; Eureka a été ajouté par-dessus sans modifier leur logique.

## Team members

- Skander Selmi
- `<member 2>`
- `<member 3>`

## Architecture

| Service | Tech | Port | Eureka name |
| --- | --- | --- | --- |
| Eureka server | Spring Boot 3.5 / Spring Cloud 2025.0.0 | 8761 | `eureka` (server, not registered) |
| candidat | Spring Boot 3.5 / Spring Cloud 2025.0.0 | 8081 | `CANDIDAT` |
| job | Spring Boot 3.5 / Spring Cloud 2025.0.0 | 8082 | `JOB` |
| meeting | Node.js / Express 5 + Swagger | 8083 (2nd instance: 8093) | `MEETING` |
| notification | Python / FastAPI + Swagger + ReDoc | 8084 (2nd instance: 8094) | `NOTIFICATION` |

Dashboard: http://localhost:8761/
Registry (XML): http://localhost:8761/eureka/apps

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

Start the Eureka server **first**, then the services (one terminal per service).

### 1. Eureka server

```bash
cd eureka-server
mvn spring-boot:run
```

### 2. meeting (Express)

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

### 3. notification (FastAPI)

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

### 4. candidat and job (Spring Boot)

```bash
cd candidat
mvn spring-boot:run
```

```bash
cd job
mvn spring-boot:run
```

Both register themselves via `eureka.client.service-url.defaultZone=http://localhost:8761/eureka`.

## Verify

```bash
curl http://localhost:8083/api/meetings/hello
curl http://localhost:8093/api/meetings/hello
curl http://localhost:8083/v3/api-docs
curl http://localhost:8084/api/notifications/hello
curl http://localhost:8094/api/notifications/hello
curl http://localhost:8084/v3/api-docs
curl http://localhost:8084/redoc
curl http://localhost:8761/eureka/apps
```

The registry must contain `MEETING` and `NOTIFICATION`, with two instances each when the second instances are running (plus `CANDIDAT` / `JOB` if started).

![Eureka dashboard](docs/eureka-dashboard.png)
