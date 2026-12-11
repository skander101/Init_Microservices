package com.awd.monolith.job.service;

import com.awd.monolith.job.dto.JobRequest;
import com.awd.monolith.job.dto.JobResponse;
import com.awd.monolith.job.entity.Category;
import com.awd.monolith.job.entity.Job;
import com.awd.monolith.job.producer.JobProducer;
import com.awd.monolith.job.repository.JobRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.LocalDate;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class JobServiceTest {

    @Mock
    private JobRepository jobRepository;
    @Mock
    private CategoryService categoryService;
    @Mock
    private JobProducer jobProducer;

    @InjectMocks
    private JobService jobService;

    @Test
    void create_sendsRabbitNotification() {
        Category category = new Category();
        category.setId(1L);
        category.setName("IT");
        when(categoryService.getCategory(1L)).thenReturn(category);
        when(jobRepository.save(any(Job.class))).thenAnswer(inv -> {
            Job j = inv.getArgument(0);
            j.setId(10L);
            return j;
        });

        JobRequest request = new JobRequest("Java Developer", "Spring Boot", true, LocalDate.of(2026, 4, 6), 1L);
        JobResponse response = jobService.create(request);

        assertEquals(10L, response.id());
        ArgumentCaptor<String> msg = ArgumentCaptor.forClass(String.class);
        verify(jobProducer, times(1)).envoyerNotification(msg.capture());
        assertEquals("Nouvelle offre disponible : Java Developer", msg.getValue());
    }
}
