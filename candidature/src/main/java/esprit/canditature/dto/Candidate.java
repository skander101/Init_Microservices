package esprit.canditature.dto;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;

@JsonIgnoreProperties(ignoreUnknown = true)
public record Candidate(Long id, String firstname, String lastname, String email, Address address) {
}
