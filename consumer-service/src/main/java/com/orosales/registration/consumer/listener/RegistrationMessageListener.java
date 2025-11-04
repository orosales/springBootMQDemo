package com.orosales.registration.consumer.listener;

import com.orosales.registration.consumer.model.Registration;
import com.orosales.registration.consumer.service.RegistrationProcessingService;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.amqp.rabbit.annotation.RabbitListener;
import org.springframework.messaging.handler.annotation.Payload;
import org.springframework.stereotype.Component;

import java.util.List;

/**
 * RabbitMQ Message Listener for Registration Messages
 * Processes messages in batches (up to 100 records)
 */
@Component
public class RegistrationMessageListener {

    private static final Logger logger = LoggerFactory.getLogger(RegistrationMessageListener.class);

    private final RegistrationProcessingService processingService;

    public RegistrationMessageListener(RegistrationProcessingService processingService) {
        this.processingService = processingService;
    }

    /**
     * Listen for registration messages from RabbitMQ
     * Processes messages in batches for better performance
     *
     * @param registrations List of registration messages (batch)
     */
    @RabbitListener(
            queues = "${rabbitmq.queue.name:registrations.queue}",
            containerFactory = "rabbitListenerContainerFactory"
    )
    public void handleRegistrationMessages(@Payload List<Registration> registrations) {
        logger.info("Received batch of {} registration message(s) from queue", registrations.size());

        if (registrations == null || registrations.isEmpty()) {
            logger.warn("Received empty batch, skipping processing");
            return;
        }

        try {
            long startTime = System.currentTimeMillis();

            // Process the batch
            for (Registration registration : registrations) {
                try {
                    logger.debug("Processing registration with reference: {}",
                            registration.getReference());
                    processingService.processSingleRegistration(registration);
                } catch (Exception e) {
                    logger.error("Failed to process registration with reference: {}",
                            registration.getReference(), e);
                    // Re-throw to trigger retry mechanism
                    throw e;
                }
            }

            long endTime = System.currentTimeMillis();
            long duration = endTime - startTime;

            logger.info("Successfully processed batch of {} registration(s) in {} ms",
                    registrations.size(), duration);

            // Log performance metrics
            if (registrations.size() > 0) {
                double avgTimePerRecord = (double) duration / registrations.size();
                logger.info("Average processing time per registration: {:.2f} ms", avgTimePerRecord);
            }

        } catch (Exception e) {
            logger.error("Error processing registration batch. Message will be retried or sent to DLQ", e);
            throw e; // Re-throw to trigger retry/DLQ mechanism
        }
    }

    /**
     * Alternative listener for single message processing
     * Uncomment if you want to support both batch and single message processing
     */
    /*
    @RabbitListener(queues = "${rabbitmq.queue.name:registrations.queue}")
    public void handleSingleRegistrationMessage(@Payload Registration registration) {
        logger.info("Received single registration message with reference: {}", registration.getReference());

        try {
            processingService.processSingleRegistration(registration);
            logger.info("Successfully processed registration with reference: {}", registration.getReference());
        } catch (Exception e) {
            logger.error("Error processing single registration message", e);
            throw e; // Re-throw to trigger retry/DLQ mechanism
        }
    }
    */
}
