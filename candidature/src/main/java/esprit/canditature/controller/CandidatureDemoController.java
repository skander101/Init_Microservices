package esprit.canditature.controller;

import esprit.canditature.dto.Candidate;
import esprit.canditature.service.ApplicationService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/mic3/candidature")
@Tag(name = "Candidature Demo", description = "Feign demo endpoint")
public class CandidatureDemoController {

    private final ApplicationService service;

    public CandidatureDemoController(ApplicationService service) {
        this.service = service;
    }

    @GetMapping("/candidat/{id}")
    @Operation(summary = "Get a candidate via Feign (demo)")
    public Candidate getCandidate(@PathVariable Long id) {
        return service.getCandidate(id);
    }
}
