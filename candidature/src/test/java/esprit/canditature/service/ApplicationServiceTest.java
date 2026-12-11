package esprit.canditature.service;

import esprit.canditature.client.CandidatClient;
import esprit.canditature.client.JobClient;
import esprit.canditature.dto.*;
import esprit.canditature.entity.Application;
import esprit.canditature.exception.BadRequestException;
import esprit.canditature.exception.ConflictException;
import esprit.canditature.repository.ApplicationRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.LocalDate;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class ApplicationServiceTest {

    @Mock
    private ApplicationRepository repository;
    @Mock
    private CandidatClient candidatClient;
    @Mock
    private JobClient jobClient;

    @InjectMocks
    private ApplicationService service;

    private Candidate candidate;
    private JobDto availableJob;
    private JobDto closedJob;

    @BeforeEach
    void setUp() {
        candidate = new Candidate(1L, "Badia", "Abouhdid", "badia@example.com", null);
        availableJob = new JobDto(1L, "Java Dev", "desc", true, LocalDate.now());
        closedJob = new JobDto(2L, "Closed", "desc", false, LocalDate.now());
    }

    @Test
    void create_ok() {
        when(candidatClient.getCandidateById(1L)).thenReturn(candidate);
        when(jobClient.getJobById(1L)).thenReturn(availableJob);
        when(repository.existsByCandidateIdAndJobId(1L, 1L)).thenReturn(false);
        when(repository.save(any(Application.class))).thenAnswer(inv -> {
            Application a = inv.getArgument(0);
            a.setId(10L);
            return a;
        });

        ApplicationResponse res = service.create(new ApplicationRequest(1L, 1L, "Motivated", LocalDate.now()));

        assertEquals(10L, res.id());
        assertEquals(1L, res.candidateId());
        assertEquals(1L, res.jobId());
        verify(repository).save(any(Application.class));
    }

    @Test
    void create_duplicate_409() {
        when(candidatClient.getCandidateById(1L)).thenReturn(candidate);
        when(jobClient.getJobById(1L)).thenReturn(availableJob);
        when(repository.existsByCandidateIdAndJobId(1L, 1L)).thenReturn(true);

        assertThrows(ConflictException.class,
                () -> service.create(new ApplicationRequest(1L, 1L, "Motivated", LocalDate.now())));
        verify(repository, never()).save(any());
    }

    @Test
    void create_closedJob_409() {
        when(candidatClient.getCandidateById(1L)).thenReturn(candidate);
        when(jobClient.getJobById(2L)).thenReturn(closedJob);

        assertThrows(ConflictException.class,
                () -> service.create(new ApplicationRequest(1L, 2L, "Motivated", LocalDate.now())));
        verify(repository, never()).save(any());
    }

    @Test
    void create_futureDate_400() {
        when(candidatClient.getCandidateById(1L)).thenReturn(candidate);
        when(jobClient.getJobById(1L)).thenReturn(availableJob);
        when(repository.existsByCandidateIdAndJobId(1L, 1L)).thenReturn(false);

        assertThrows(BadRequestException.class,
                () -> service.create(new ApplicationRequest(1L, 1L, "Motivated", LocalDate.now().plusDays(1))));
    }

    @Test
    void update_futureDate_400() {
        Application existing = new Application();
        existing.setId(5L);
        existing.setCandidateId(1L);
        existing.setJobId(1L);
        existing.setMotivation("old");
        existing.setApplicationDate(LocalDate.now());
        when(repository.findById(5L)).thenReturn(Optional.of(existing));

        assertThrows(BadRequestException.class,
                () -> service.update(5L, new ApplicationUpdateRequest("new", LocalDate.now().plusDays(2))));
        verify(repository, never()).save(any());
    }
}
