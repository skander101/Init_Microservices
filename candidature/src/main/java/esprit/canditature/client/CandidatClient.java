package esprit.canditature.client;

import esprit.canditature.dto.Candidate;
import org.springframework.cloud.openfeign.FeignClient;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;

@FeignClient(name = "CANDIDAT")
public interface CandidatClient {

    @GetMapping("/api/candidates/{id}")
    Candidate getCandidateById(@PathVariable("id") Long id);
}
