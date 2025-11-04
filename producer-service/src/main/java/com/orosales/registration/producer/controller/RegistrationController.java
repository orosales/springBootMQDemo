package com.orosales.registration.producer.controller;

import com.orosales.registration.producer.dto.ApiResponse;
import com.orosales.registration.producer.dto.Registration;
import com.orosales.registration.producer.service.RegistrationPublisherService;
import jakarta.validation.Valid;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.validation.FieldError;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.annotation.*;

import java.util.HashMap;
import java.util.List;
import java.util.Map;

/**
 * REST Controller for registration submission
 * Accepts registration data and publishes to RabbitMQ
 */
@RestController
@RequestMapping("/api/registrations")
public class RegistrationController {

    private static final Logger logger = LoggerFactory.getLogger(RegistrationController.class);

    private final RegistrationPublisherService publisherService;

    public RegistrationController(RegistrationPublisherService publisherService) {
        this.publisherService = publisherService;
    }

    /**
     * Submit registrations for processing
     * POST /api/registrations
     *
     * @param registrations List of registrations to process
     * @return Response indicating success or failure
     */
    @PostMapping
    public ResponseEntity<ApiResponse> submitRegistrations(
            @Valid @RequestBody List<Registration> registrations) {

        logger.info("Received request to submit {} registration(s)", registrations.size());

        if (registrations == null || registrations.isEmpty()) {
            logger.warn("Received empty registration list");
            return ResponseEntity
                    .badRequest()
                    .body(ApiResponse.error("Registration list cannot be empty"));
        }

        try {
            int publishedCount = publisherService.publishRegistrations(registrations);

            String message = String.format("%d registration(s) accepted for processing",
                    publishedCount);

            logger.info("Successfully accepted {} registration(s) for processing", publishedCount);

            return ResponseEntity
                    .status(HttpStatus.ACCEPTED)
                    .body(ApiResponse.success(message, publishedCount));

        } catch (Exception e) {
            logger.error("Error processing registrations", e);
            return ResponseEntity
                    .status(HttpStatus.INTERNAL_SERVER_ERROR)
                    .body(ApiResponse.error("Failed to process registrations: " + e.getMessage()));
        }
    }

    /**
     * Health check endpoint
     * GET /api/registrations/health
     */
    @GetMapping("/health")
    public ResponseEntity<Map<String, String>> health() {
        Map<String, String> health = new HashMap<>();
        health.put("status", "UP");
        health.put("service", "Producer Service");
        return ResponseEntity.ok(health);
    }

    /**
     * Global exception handler for validation errors
     */
    @ExceptionHandler(MethodArgumentNotValidException.class)
    public ResponseEntity<Map<String, Object>> handleValidationExceptions(
            MethodArgumentNotValidException ex) {

        Map<String, String> errors = new HashMap<>();
        ex.getBindingResult().getAllErrors().forEach((error) -> {
            String fieldName = ((FieldError) error).getField();
            String errorMessage = error.getDefaultMessage();
            errors.put(fieldName, errorMessage);
        });

        Map<String, Object> response = new HashMap<>();
        response.put("success", false);
        response.put("message", "Validation failed");
        response.put("errors", errors);

        logger.warn("Validation errors: {}", errors);

        return ResponseEntity
                .badRequest()
                .body(response);
    }

    /**
     * Global exception handler for all other exceptions
     */
    @ExceptionHandler(Exception.class)
    public ResponseEntity<ApiResponse> handleGlobalException(Exception ex) {
        logger.error("Unexpected error", ex);
        return ResponseEntity
                .status(HttpStatus.INTERNAL_SERVER_ERROR)
                .body(ApiResponse.error("An unexpected error occurred: " + ex.getMessage()));
    }
}
