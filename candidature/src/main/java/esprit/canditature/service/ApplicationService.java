package esprit.canditature.service;

import esprit.canditature.client.CandidatClient;
import esprit.canditature.client.JobClient;
import esprit.canditature.dto.*;
import esprit.canditature.entity.Application;
import esprit.canditature.exception.BadRequestException;
import esprit.canditature.exception.ConflictException;
import esprit.canditature.exception.ResourceNotFoundException;
import esprit.canditature.repository.ApplicationRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.util.List;

@Service
public class ApplicationService {

    private final ApplicationRepository repository;
    private final CandidatClient candidatClient;
    private final JobClient jobClient;

    public ApplicationService(ApplicationRepository repository, CandidatClient candidatClient, JobClient jobClient) {
        this.repository = repository;
        this.candidatClient = candidatClient;
        this.jobClient = jobClient;
    }

    @Transactional(readOnly = true)
    public List<ApplicationResponse> findAll(Long candidateId, Long jobId) {
        List<Application> apps;
        if (candidateId != null && jobId != null) {
            apps = repository.findByCandidateIdAndJobId(candidateId, jobId);
        } else if (candidateId != null) {
            apps = repository.findByCandidateId(candidateId);
        } else if (jobId != null) {
            apps = repository.findByJobId(jobId);
        } else {
            apps = repository.findAll();
        }
        return apps.stream().map(this::toResponse).toList();
    }

    @Transactional(readOnly = true)
    public ApplicationDetailResponse findById(Long id) {
        Application app = repository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Application not found: " + id));
        Candidate candidate = candidatClient.getCandidateById(app.getCandidateId());
        JobDto job = jobClient.getJobById(app.getJobId());
        return new ApplicationDetailResponse(app.getId(), app.getMotivation(), app.getApplicationDate(), candidate, job);
    }

    @Transactional
    public ApplicationResponse create(ApplicationRequest request) {
        Candidate candidate = candidatClient.getCandidateById(request.candidateId());
        if (candidate == null) {
            throw new ResourceNotFoundException("Candidate not found: " + request.candidateId());
        }

        JobDto job = jobClient.getJobById(request.jobId());
        if (job == null) {
            throw new ResourceNotFoundException("Job not found: " + request.jobId());
        }
        if (!job.available()) {
            throw new ConflictException("Job is not available: " + request.jobId());
        }
        if (repository.existsByCandidateIdAndJobId(request.candidateId(), request.jobId())) {
            throw new ConflictException("Candidate already applied to this job");
        }

        LocalDate date = request.applicationDate() != null ? request.applicationDate() : LocalDate.now();
        if (date.isAfter(LocalDate.now())) {
            throw new BadRequestException("applicationDate must not be in the future");
        }

        Application app = new Application();
        app.setCandidateId(request.candidateId());
        app.setJobId(request.jobId());
        app.setMotivation(request.motivation());
        app.setApplicationDate(date);
        return toResponse(repository.save(app));
    }

    @Transactional
    public ApplicationResponse update(Long id, ApplicationUpdateRequest request) {
        Application app = repository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Application not found: " + id));
        LocalDate date = request.applicationDate() != null ? request.applicationDate() : app.getApplicationDate();
        if (date != null && date.isAfter(LocalDate.now())) {
            throw new BadRequestException("applicationDate must not be in the future");
        }
        app.setMotivation(request.motivation());
        app.setApplicationDate(date);
        return toResponse(repository.save(app));
    }

    @Transactional
    public void delete(Long id) {
        Application app = repository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Application not found: " + id));
        repository.delete(app);
    }

    public Candidate getCandidate(Long id) {
        Candidate candidate = candidatClient.getCandidateById(id);
        if (candidate == null) {
            throw new ResourceNotFoundException("Candidate not found: " + id);
        }
        return candidate;
    }

    private ApplicationResponse toResponse(Application app) {
        return new ApplicationResponse(app.getId(), app.getCandidateId(), app.getJobId(), app.getMotivation(), app.getApplicationDate());
    }
}
