package esprit.canditature.dto;

import java.time.LocalDate;

public record ApplicationDetailResponse(
        Long id,
        String motivation,
        LocalDate applicationDate,
        Candidate candidate,
        JobDto job
) {
}
