package com.orosales.registration.consumer.service;

import com.orosales.registration.consumer.dao.RegistrationDao;
import com.orosales.registration.consumer.model.Debtor;
import com.orosales.registration.consumer.model.Registration;
import com.orosales.registration.consumer.model.SecuredParty;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

/**
 * Service for processing registration messages
 * Handles persistence with transaction management
 */
@Service
public class RegistrationProcessingService {

    private static final Logger logger = LoggerFactory.getLogger(RegistrationProcessingService.class);

    private final RegistrationDao registrationDao;

    public RegistrationProcessingService(RegistrationDao registrationDao) {
        this.registrationDao = registrationDao;
    }

    /**
     * Process a batch of registration messages
     * Each registration is processed in its own transaction
     *
     * @param registrations List of registrations to process
     */
    public void processBatch(List<Registration> registrations) {
        logger.info("Processing batch of {} registration(s)", registrations.size());

        int successCount = 0;
        int failureCount = 0;

        for (Registration registration : registrations) {
            try {
                processSingleRegistration(registration);
                successCount++;
            } catch (Exception e) {
                failureCount++;
                logger.error("Failed to process registration with reference: {}. Error: {}",
                        registration.getReference(), e.getMessage(), e);
                // Re-throw to trigger retry/DLQ mechanism
                throw new RuntimeException("Batch processing failed for registration: " +
                        registration.getReference(), e);
            }
        }

        logger.info("Batch processing completed. Success: {}, Failed: {}",
                successCount, failureCount);
    }

    /**
     * Process a single registration with all its related entities
     * Wrapped in a transaction to ensure atomicity
     *
     * @param registration Registration to process
     */
    @Transactional
    public void processSingleRegistration(Registration registration) {
        logger.debug("Processing registration with reference: {}", registration.getReference());

        try {
            // Step 1: Insert the main registration record
            Long registrationId = registrationDao.insertRegistration(registration);
            logger.debug("Inserted registration with ID: {}", registrationId);

            // Step 2: Insert all debtors
            if (registration.getDebtors() != null && !registration.getDebtors().isEmpty()) {
                for (Debtor debtor : registration.getDebtors()) {
                    Long debtorId = registrationDao.insertDebtor(registrationId, debtor);
                    logger.debug("Inserted debtor with ID: {} for registration ID: {}",
                            debtorId, registrationId);
                }
            }

            // Step 3: Insert all secured parties
            if (registration.getSecuredParties() != null && !registration.getSecuredParties().isEmpty()) {
                for (SecuredParty securedParty : registration.getSecuredParties()) {
                    Long securedPartyId = registrationDao.insertSecuredParty(registrationId, securedParty);
                    logger.debug("Inserted secured party with ID: {} for registration ID: {}",
                            securedPartyId, registrationId);
                }
            }

            logger.info("Successfully processed registration with reference: {} (ID: {})",
                    registration.getReference(), registrationId);

        } catch (Exception e) {
            logger.error("Error processing registration with reference: {}. Transaction will be rolled back.",
                    registration.getReference(), e);
            throw new RuntimeException("Failed to process registration: " + e.getMessage(), e);
        }
    }

    /**
     * Validate registration data before processing
     *
     * @param registration Registration to validate
     * @return true if valid, false otherwise
     */
    private boolean isValidRegistration(Registration registration) {
        if (registration == null) {
            logger.warn("Received null registration");
            return false;
        }

        if (registration.getReference() == null || registration.getReference().isBlank()) {
            logger.warn("Registration has no reference");
            return false;
        }

        if (registration.getDebtors() == null || registration.getDebtors().isEmpty()) {
            logger.warn("Registration has no debtors: {}", registration.getReference());
            return false;
        }

        if (registration.getSecuredParties() == null || registration.getSecuredParties().isEmpty()) {
            logger.warn("Registration has no secured parties: {}", registration.getReference());
            return false;
        }

        return true;
    }
}
