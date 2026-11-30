# Réponses – Partie 2 : Lire l'état d'un microservice

Configuration relevée le 27/11/2026. Les valeurs ci-dessous proviennent des services réellement démarrés
(Eureka `8761`, Candidat `8081`, Job `8082`) après 5 appels à `GET /api/candidates`.

## 1. Configuration vérifiée / ajoutée

Pour **Candidat**, **Candidature** et **Job**, les propriétés suivantes sont présentes dans
`src/main/resources/application.properties` :

```properties
management.endpoints.web.exposure.include=health,info,metrics
management.endpoint.health.show-details=always
eureka.client.healthcheck.enabled=true
management.info.env.enabled=true
info.app.name=<candidat|candidature|job>
info.app.version=1.0.0
info.app.description=<description du service>
info.app.team=NOM_EQUIPE
```

La dépendance `org.springframework.boot:spring-boot-starter-actuator` a aussi été ajoutée là où elle
manquait (les sources de départ ne contenaient ni la dépendance ni les propriétés `management.*`).
Aucune autre dépendance ni aucun paramètre existant n'a été modifié.

Deux jeux de sources coexistent :
- `Downloads/Compressed/backend/microservices/{candidat,canditature,job}` : services nommés dans
  l'énoncé, dont Candidature sur le port `8085` (dossier épelé `canditature`).
- `eureka-lab/{candidat,job}` : versions clientes Eureka utilisées pour la vérification dashboard.
  Elles ont reçu la même configuration actuator sans toucher à leur enregistrement Eureka.

## 2. `/actuator/health` – Job (`http://localhost:8082/actuator/health`)

Réponse observée (extraits) :

```json
{
  "status": "UP",
  "components": {
    "db": {"status": "UP", "details": {"database": "MySQL", "validationQuery": "isValid()"}},
    "diskSpace": {"status": "UP"},
    "discoveryComposite": {"status": "UP"},
    "ping": {"status": "UP"}
  }
}
```

Le composant `db` remonte bien **MySQL**. Le statut global est calculé à partir des composants :
un seul composant `DOWN` suffit à rendre le service `DOWN` (HTTP 503).

| Statut | Signification |
| --- | --- |
| `UP` | Le service fonctionne. |
| `DOWN` | Le service ou l'un de ses composants est en panne (HTTP 503). |
| `OUT_OF_SERVICE` | Le service a été retiré volontairement. |
| `UNKNOWN` | L'état ne peut pas être déterminé. |

## 3. Panne MySQL à provoquer manuellement

1. Arrêter MySQL depuis le panneau de contrôle XAMPP/WAMP (ou `sudo systemctl stop mysql` /
   `sudo service mysql stop`).
2. Appeler `curl http://localhost:8082/actuator/health` : le composant `db` passe `DOWN`, le statut
   global passe `DOWN` et la réponse est un 503.
3. Ouvrir `http://localhost:8761` : avec `eureka.client.healthcheck.enabled=true`, l'instance `JOB`
   passe `UP` → `DOWN` et n'est plus proposée aux autres services.
4. Redémarrer MySQL puis revérifier `/actuator/health` (`db` = `UP`) et le dashboard (`JOB` = `UP`).

La panne n'a pas été provoquée ici pour ne pas arrêter le MySQL local utilisé par les autres services.

## 4. `/actuator/info` – Candidat (`http://localhost:8081/actuator/info`)

```json
{
  "app": {
    "name": "candidat",
    "version": "1.0.0",
    "description": "Microservice de gestion des candidats",
    "team": "NOM_EQUIPE"
  }
}
```

Le registre Eureka confirme les liens des instances :

```text
CANDIDAT : status=UP, statusPageUrl=http://192.168.1.174:8081/actuator/info,
           healthCheckUrl=http://192.168.1.174:8081/actuator/health
JOB      : status=UP, statusPageUrl=http://192.168.1.174:8082/actuator/info,
           healthCheckUrl=http://192.168.1.174:8082/actuator/health
```

Un clic sur l'instance `CANDIDAT` dans le dashboard ouvre donc bien `/actuator/info`.

## 5. `/actuator/metrics` – Candidat

Après 5 appels à `GET /api/candidates`, `http://localhost:8081/actuator/metrics` liste 65 métriques,
dont `jvm.memory.used` et `http.server.requests`.

`GET /actuator/metrics/jvm.memory.used` (au moment de la lecture) :

```json
{"name":"jvm.memory.used","measurements":[{"statistic":"VALUE","value":1.84172984E8}]}
```

soit environ **184 Mo** de mémoire utilisée.

`GET /actuator/metrics/http.server.requests` :

```json
{"measurements":[
  {"statistic":"COUNT","value":8.0},
  {"statistic":"TOTAL_TIME","value":0.255496903},
  {"statistic":"MAX","value":0.116057993}
]}
```

`GET /actuator/metrics/http.server.requests?tag=status:200` :

```json
{"measurements":[
  {"statistic":"COUNT","value":9.0},
  {"statistic":"TOTAL_TIME","value":0.279307929},
  {"statistic":"MAX","value":0.116057993}
]}
```

**Réponses à la question :**
- **COUNT** : 8 requêtes HTTP traitées au moment de la lecture (9 avec le filtre `status:200`, car
  l'appel de métriques lui-même est alors compté). Les appels `/actuator/*` sont inclus ; le compteur
  augmente en continu.
- **MAX** : 0,116057993 seconde, soit environ **116 ms** pour la requête la plus lente.
- **Avec `tag=status:200`** : seules les requêtes ayant répondu 200 sont retenues ; ici elles sont
  toutes en succès, donc COUNT passe à 9 et MAX reste identique. Les tags disponibles sont
  `method`, `uri`, `status`, `outcome`, `error` et `exception`.

## Fichiers modifiés

```text
Downloads/Compressed/backend/microservices/candidat/pom.xml
Downloads/Compressed/backend/microservices/candidat/src/main/resources/application.properties
Downloads/Compressed/backend/microservices/canditature/pom.xml
Downloads/Compressed/backend/microservices/canditature/src/main/resources/application.properties
Downloads/Compressed/backend/microservices/job/pom.xml
Downloads/Compressed/backend/microservices/job/src/main/resources/application.properties
eureka-lab/candidat/pom.xml
eureka-lab/candidat/src/main/resources/application.properties
eureka-lab/job/pom.xml
eureka-lab/job/src/main/resources/application.properties
```
