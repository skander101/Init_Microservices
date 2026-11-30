package com.awd.gateway.config;

import org.springframework.cloud.gateway.route.RouteLocator;
import org.springframework.cloud.gateway.route.builder.RouteLocatorBuilder;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Profile;

@Configuration
@Profile("static")
public class StaticRoutesConfig {

    @Bean
    public RouteLocator staticRouteLocator(RouteLocatorBuilder builder) {
        return builder.routes()
                .route("candidat-api-java", r -> r.order(1).path("/candidat/api/**")
                        .filters(f -> f.rewritePath("/candidat/api/(?<resource>[^/]+)(?<suffix>/.*)?", "/api/${resource}${suffix}"))
                        .uri("http://localhost:8081"))
                .route("candidat-java", r -> r.order(2).path("/candidat/**")
                        .filters(f -> f.rewritePath("/candidat(?<suffix>/.*)?", "/api/candidates${suffix}"))
                        .uri("http://localhost:8081"))
                .route("job-api-java", r -> r.order(1).path("/jobs/api/**")
                        .filters(f -> f.rewritePath("/jobs/api/(?<resource>[^/]+)(?<suffix>/.*)?", "/api/${resource}${suffix}"))
                        .uri("http://localhost:8082"))
                .route("job-java", r -> r.order(2).path("/jobs/**")
                        .filters(f -> f.rewritePath("/jobs(?<suffix>/.*)?", "/api/jobs${suffix}"))
                        .uri("http://localhost:8082"))
                .route("candidat-raw-api-java", r -> r.order(1)
                        .path("/api/candidates/**", "/api/addresses/**")
                        .uri("http://localhost:8081"))
                .route("job-raw-api-java", r -> r.order(1)
                        .path("/api/jobs/**", "/api/categories/**")
                        .uri("http://localhost:8082"))
                .route("candidat-docs-java", r -> r.order(0).path("/candidat-docs/v3/api-docs")
                        .filters(f -> f.rewritePath("/candidat-docs/v3/api-docs", "/v3/api-docs"))
                        .uri("http://localhost:8081"))
                .route("job-docs-java", r -> r.order(0).path("/job-docs/v3/api-docs")
                        .filters(f -> f.rewritePath("/job-docs/v3/api-docs", "/v3/api-docs"))
                        .uri("http://localhost:8082"))
                .build();
    }
}
