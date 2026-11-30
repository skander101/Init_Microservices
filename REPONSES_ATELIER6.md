# Réponses – Atelier 6 : API Gateway

## Vrai code source (le sujet contient des incohérences)

| Service | Port réel | `spring.application.name` | Prefixe controller |
| --- | --- | --- | --- |
| Eureka | 8761 | — | — |
| Candidat | 8081 | `candidat` | `/api/candidates` (et `/api/addresses`) |
| Job | 8082 | `job` | `/api/jobs` (et `/api/categories`) |
| Candidature | 8085 | `canditature` | `/mic3/candidature` (dans `Compressed/backend`, pas dans `eureka-lab`) |
| Gateway | 8080 | `gateway` | routes `/candidat/**`, `/jobs/**` |

Les routes gateway réécrivent :
- `/candidat` → `/api/candidates` sur `lb://candidat`
- `/jobs` → `/api/jobs` sur `lb://job`
- `/candidat-docs/v3/api-docs` → `/v3/api-docs` sur `lb://candidat`
- `/job-docs/v3/api-docs` → `/v3/api-docs` sur `lb://job`
- `/api/**` est aussi routé sans réécriture vers le service correspondant

Les documents OpenAPI publient un serveur vide (l'origine courante) : « Try it out » appelle donc
`http://localhost:18080/api/...` depuis la gateway et `http://localhost:8081/api/...` ou
`http://localhost:8082/api/...` depuis Swagger service. Les alias `/api/candidates/**`,
`/api/addresses/**`, `/api/jobs/**` et `/api/categories/**` (ordre 1) rendent cela possible.
Les routes préfixées `/candidat/api/**` et `/jobs/api/**` (ordre 1) restent disponibles pour
`/candidat/api/candidates`, `/candidat/api/addresses`, `/jobs/api/jobs` et `/jobs/api/categories`.

Le profil par défaut est `dynamic` (`spring.profiles.default=dynamic`) ; le profil `static` utilise
`http://localhost:8081` / `http://localhost:8082` et est aussi défini en Java via `StaticRoutesConfig`
(`@Profile("static")`).

## Q 2.b — Algorithme par défaut

Le défaut de Spring Cloud LoadBalancer est **Round Robin**. Les logs de la gateway l'ont confirmé
pour `job` :

```text
WARN  o.s.c.l.core.RoundRobinLoadBalancer : No servers available for service: job
```

Pour `candidat`, la classe observée est bien la nôtre :

```text
WARN  o.s.c.l.core.RandomLoadBalancer : No servers available for service: candidat
```

Ces logs ont été relevés pendant une panne MySQL (instances `DOWN`, donc aucune cible). Le test complet
à deux instances avec des requêtes réussies n'a pas pu être terminé ; la commande est donnée ci-dessous.

## Q 3 — Autres algorithmes et configuration Random

Algorithmes/suppliers courants de Spring Cloud LoadBalancer :
- `RoundRobinLoadBalancer` (défaut) ;
- `RandomLoadBalancer` (utilisé ici pour `candidat`) ;
- `ZonePreferenceServiceInstanceListSupplier`, `SameInstancePreferenceServiceInstanceListSupplier`,
  `HintBasedServiceInstanceListSupplier`, `HealthCheckServiceInstanceListSupplier`,
  `RequestBasedStickySessionServiceInstanceListSupplier`, `WeightedServiceInstanceListSupplier`,
  `SubsetServiceInstanceListSupplier`.

Configuration ciblée :
- `CandidatLoadBalancerConfig` contient le `@Bean ReactorLoadBalancer<ServiceInstance>` construit avec
  `new RandomLoadBalancer(factory.getLazyProvider(name, ServiceInstanceListSupplier.class), name)`.
- **Cette classe n'est pas annotée `@Configuration`** ; sinon le bean s'appliquerait à tous les services.
- `GatewayLoadBalancerConfiguration` est `@Configuration` et porte
  `@LoadBalancerClient(name = "candidat", configuration = CandidatLoadBalancerConfig.class)`.
  `job` continue donc d'utiliser le Round Robin par défaut.

Test : lancer une 2e instance Candidat avec `--server.port=8091`, vérifier 2 instances `CANDIDAT` dans
Eureka, puis :

```bash
for i in $(seq 1 10); do curl -s -o /dev/null -w '%{http_code} ' http://localhost:8080/candidat; done
```

Dans la console gateway (logs DEBUG), les appels `candidat` doivent montrer des cibles `8081`/`8091`
dans un ordre aléatoire, alors que deux instances `job` alterneraient régulièrement.

## Étapes manuelles

1. Démarrer MySQL, vérifier `ss -ltn | grep 3306`.
2. Lancer `EurekaApplication` (8761), puis `AwdMonolithApplication` de `candidat` (8081) et de `job`
   (8082) dans IntelliJ.
3. Lancer une 2e instance de `candidat` avec les arguments programme `--server.port=8091`.
4. Lancer `GatewayApplication` avec `--server.port=18080` si Apache occupe déjà 8080, sinon sur 8080.
5. Vérifier `http://localhost:8761` : `CANDIDAT` ×2, `JOB`, `GATEWAY` en `UP`.
6. Capturer `http://localhost:<gateway>/swagger-ui.html` (listes **Candidat** et **Job**), la console
   gateway avec les logs `Route matched` / `RandomLoadBalancer`, et le résultat du run Postman.
7. Importer `postman/Atelier_API_Gateway.postman_collection.json` dans Postman, mettre la variable
   `gateway` à `http://localhost:<gateway>`, lancer la collection ; exporter le résultat.

Variante statique : relancer la gateway avec `--spring.profiles.active=static --server.port=18081`.

## Build

```bash
mvn clean package -DskipTests          # gateway : OK
mvn clean package -Dmaven.test.skip=true   # candidat, job : OK
```

`mvn clean package -DskipTests` échoue sur `candidat` et `job` à cause d'une erreur de compilation
**préexistante** dans `src/test/java/com/awd/monolith/AwdMonolithApiIntegrationTest.java:120`
(`post(String)` appelé alors que la méthode attend `post(String, String)`). Aucun test n'a été modifié.

## Fichiers créés

```text
eureka-lab/gateway/pom.xml
eureka-lab/gateway/src/main/java/com/awd/gateway/GatewayApplication.java
eureka-lab/gateway/src/main/java/com/awd/gateway/config/StaticRoutesConfig.java
eureka-lab/gateway/src/main/java/com/awd/gateway/loadbalancer/CandidatLoadBalancerConfig.java
eureka-lab/gateway/src/main/java/com/awd/gateway/loadbalancer/GatewayLoadBalancerConfiguration.java
eureka-lab/gateway/src/main/resources/application.properties
eureka-lab/gateway/src/main/resources/application-dynamic.properties
eureka-lab/gateway/src/main/resources/application-static.properties
eureka-lab/postman/Atelier_API_Gateway.postman_collection.json
eureka-lab/REPONSES_ATELIER6.md
```

Aucune modification des sources Eureka des services Candidat/Job ; springdoc 2.8.9 (webmvc) et les
annotations `@Tag`/`@Operation`/`@ApiResponse` étaient déjà présents dans leurs controllers.
