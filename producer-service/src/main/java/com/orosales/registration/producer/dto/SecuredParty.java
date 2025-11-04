package com.orosales.registration.producer.dto;

import com.fasterxml.jackson.annotation.JsonProperty;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.io.Serializable;

/**
 * Secured Party Data Transfer Object
 * Represents a secured party (creditor) in a registration
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class SecuredParty implements Serializable {

    private static final long serialVersionUID = 1L;

    @NotBlank(message = "Enterprise name is required")
    @Size(max = 200, message = "Enterprise name must not exceed 200 characters")
    @JsonProperty("enterpriseName")
    private String enterpriseName;

    @NotBlank(message = "Contact last name is required")
    @Size(max = 100, message = "Contact last name must not exceed 100 characters")
    @JsonProperty("contactLastName")
    private String contactLastName;

    @NotNull(message = "Secured party address is required")
    @Valid
    @JsonProperty("address")
    private Address address;
}
