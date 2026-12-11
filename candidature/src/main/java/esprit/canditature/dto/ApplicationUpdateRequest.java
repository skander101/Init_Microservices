package esprit.canditature.dto;

import jakarta.validation.constraints.NotBlank;

import java.time.LocalDate;

public record ApplicationUpdateRequest(
        @NotBlank(message = "motivation is required") String motivation,
        LocalDate applicationDate
) {
}
