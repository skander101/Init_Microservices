package esprit.canditature.dto;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;

import java.time.LocalDate;

@JsonIgnoreProperties(ignoreUnknown = true)
public record JobDto(Long id, String name, String description, boolean available, LocalDate date) {
}
