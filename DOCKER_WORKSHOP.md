# Docker Workshop (KillerCoda Ubuntu playground)

Replace `<DOCKERHUB_USER>` with your Docker Hub username (the same one used for `docker login` / `docker push`).

## Images (v1.0)
- `<DOCKERHUB_USER>/eureka-server:v1.0` (8761)
- `<DOCKERHUB_USER>/gateway:v1.0` (18080)
- `<DOCKERHUB_USER>/candidat:v1.0` (8081)
- `<DOCKERHUB_USER>/job:v1.0` (8082)
- `<DOCKERHUB_USER>/candidature:v1.0` (8085)
- `<DOCKERHUB_USER>/meeting:v1.0` (8083)
- `<DOCKERHUB_USER>/notification:v1.0` (8084)

## Pull + run (example: gateway)
```bash
docker pull <DOCKERHUB_USER>/gateway:v1.0
docker image ls

docker run -d -p 8082:18080 --name gateway1 <DOCKERHUB_USER>/gateway:v1.0
docker ps

curl http://localhost:8082/actuator/health
```

## Run the others (examples)
```bash
docker pull <DOCKERHUB_USER>/eureka-server:v1.0
docker run -d -p 8761:8761 --name eureka1 <DOCKERHUB_USER>/eureka-server:v1.0
curl http://localhost:8761/actuator/health

docker pull <DOCKERHUB_USER>/candidat:v1.0
docker run -d -p 8081:8081 --name candidat1 <DOCKERHUB_USER>/candidat:v1.0

docker pull <DOCKERHUB_USER>/job:v1.0
docker run -d -p 8082:8082 --name job1 <DOCKERHUB_USER>/job:v1.0

docker pull <DOCKERHUB_USER>/candidature:v1.0
docker run -d -p 8085:8085 --name candidature1 <DOCKERHUB_USER>/candidature:v1.0

docker pull <DOCKERHUB_USER>/meeting:v1.0
docker run -d -p 8083:8083 --name meeting1 <DOCKERHUB_USER>/meeting:v1.0
curl http://localhost:8083/api/meetings/hello

docker pull <DOCKERHUB_USER>/notification:v1.0
docker run -d -p 8084:8084 --name notification1 <DOCKERHUB_USER>/notification:v1.0
curl http://localhost:8084/api/notifications/hello
```

> Note: `candidat`/`job` need MySQL, `job`/`candidat` messaging needs RabbitMQ, and gateway routes need Eureka + downstream services + Keycloak (per `application.properties`). The `eureka-server`, `meeting`, and `notification` examples run standalone.

## Expose the port in KillerCoda (Traffic / Ports)
1. Open the top-right menu.
2. Click **Traffic / Ports**.
3. Enter the custom port (e.g. `8082` for the gateway example, or `8761`/`8083`/`8084`).
4. Click **Access**.
5. Append the endpoint path to the opened URL (e.g. `/actuator/health`, `/api/meetings/hello`).

Use tag `v1.0` everywhere.
