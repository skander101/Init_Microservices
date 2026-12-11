package com.awd.monolith.job.producer;

import org.springframework.amqp.rabbit.core.RabbitTemplate;
import org.springframework.stereotype.Service;

@Service
public class JobProducer {

    public static final String JOB_QUEUE = "jobQueue";

    private final RabbitTemplate rabbitTemplate;

    public JobProducer(RabbitTemplate rabbitTemplate) {
        this.rabbitTemplate = rabbitTemplate;
    }

    public void envoyerNotification(String message) {
        rabbitTemplate.convertAndSend(JOB_QUEUE, message);
        System.out.println("Notification envoyée à RabbitMQ : " + message);
    }
}
