package com.orosales.registration.producer.dto;

import com.fasterxml.jackson.annotation.JsonProperty;
import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.io.Serializable;
import java.util.List;

/**
 * Registration Data Transfer Object
 * Represents a complete registration with debtors and secured parties
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class Registration implements Serializable {

    private static final long serialVersionUID = 1L;

    @NotBlank(message = "Province is required")
    @Size(max = 10, message = "Province must not exceed 10 characters")
    @JsonProperty("province")
    private String province;

    @NotBlank(message = "Type of registration is required")
    @Size(max = 50, message = "Type of registration must not exceed 50 characters")
    @JsonProperty("typeOfRegistration")
    private String typeOfRegistration;

    @NotBlank(message = "Reference is required")
    @Size(max = 100, message = "Reference must not exceed 100 characters")
    @JsonProperty("reference")
    private String reference;

    @NotNull(message = "Term infinite flag is required")
    @JsonProperty("termInfinite")
    private Boolean termInfinite;

    @Min(value = 1, message = "Term in years must be at least 1")
    @Max(value = 999, message = "Term in years must not exceed 999")
    @JsonProperty("termInYears")
    private Integer termInYears;

    @NotEmpty(message = "At least one debtor is required")
    @Valid
    @JsonProperty("debtors")
    private List<Debtor> debtors;

    @NotEmpty(message = "At least one secured party is required")
    @Valid
    @JsonProperty("securedParties")
    private List<SecuredParty> securedParties;

    @NotBlank(message = "Collateral description is required")
    @Size(max = 4000, message = "Collateral description must not exceed 4000 characters")
    @JsonProperty("collateral")
    private String collateral;

    /**
     * Custom validation: if termInfinite is true, termInYears must be null
     * if termInfinite is false, termInYears must not be null
     */
    @AssertTrue(message = "Term in years must be null when term is infinite, and must be provided when term is not infinite")
    private boolean isTermLogicValid() {
        if (termInfinite == null) {
            return true; // Let @NotNull handle this
        }

        if (termInfinite) {
            return termInYears == null;
        } else {
            return termInYears != null;
        }
    }
}
