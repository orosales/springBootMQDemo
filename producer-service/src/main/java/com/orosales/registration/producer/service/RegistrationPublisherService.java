package com.orosales.registration.producer.service;

import com.orosales.registration.producer.dto.Registration;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.amqp.rabbit.core.RabbitTemplate;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import java.util.List;

/**
 * Service for publishing registration messages to RabbitMQ
 */
@Service
public class RegistrationPublisherService {

    private static final Logger logger = LoggerFactory.getLogger(RegistrationPublisherService.class);

    private final RabbitTemplate rabbitTemplate;

    @Value("${rabbitmq.exchange.name:registrations.exchange}")
    private String exchangeName;

    @Value("${rabbitmq.routing.key:registrations.routing.key}")
    private String routingKey;

    public RegistrationPublisherService(RabbitTemplate rabbitTemplate) {
        this.rabbitTemplate = rabbitTemplate;
    }

    /**
     * Publish a list of registrations to RabbitMQ
     * Each registration is sent as a separate message
     *
     * @param registrations List of registrations to publish
     * @return Number of successfully published messages
     */
    public int publishRegistrations(List<Registration> registrations) {
        logger.info("Starting to publish {} registration(s) to RabbitMQ", registrations.size());

        int successCount = 0;
        int failureCount = 0;

        for (Registration registration : registrations) {
            try {
                publishSingleRegistration(registration);
                successCount++;
                logger.debug("Successfully published registration with reference: {}", registration.getReference());
            } catch (Exception e) {
                failureCount++;
                logger.error("Failed to publish registration with reference: {}. Error: {}",
                        registration.getReference(), e.getMessage(), e);
            }
        }

        logger.info("Published {} registration(s) successfully, {} failed",
                successCount, failureCount);

        if (failureCount > 0) {
            throw new RuntimeException(String.format(
                    "Failed to publish %d out of %d registration(s)",
                    failureCount, registrations.size()));
        }

        return successCount;
    }

    /**
     * Publish a single registration to RabbitMQ
     *
     * @param registration Registration to publish
     */
    public void publishSingleRegistration(Registration registration) {
        logger.debug("Publishing registration to exchange: {}, routing key: {}, reference: {}",
                exchangeName, routingKey, registration.getReference());

        try {
            rabbitTemplate.convertAndSend(exchangeName, routingKey, registration);
            logger.info("Successfully sent registration message for reference: {}",
                    registration.getReference());
        } catch (Exception e) {
            logger.error("Error publishing registration with reference: {}",
                    registration.getReference(), e);
            throw new RuntimeException("Failed to publish registration to RabbitMQ", e);
        }
    }
}
