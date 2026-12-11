package esprit.canditature.client;

import esprit.canditature.dto.JobDto;
import org.springframework.cloud.openfeign.FeignClient;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;

@FeignClient(name = "JOB")
public interface JobClient {

    @GetMapping("/api/jobs/{id}")
    JobDto getJobById(@PathVariable("id") Long id);
}
