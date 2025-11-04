package com.orosales.registration.producer.dto;

import com.fasterxml.jackson.annotation.JsonFormat;
import com.fasterxml.jackson.annotation.JsonProperty;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Past;
import jakarta.validation.constraints.Size;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.io.Serializable;
import java.time.LocalDate;

/**
 * Debtor Data Transfer Object
 * Represents an individual debtor in a registration
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class Debtor implements Serializable {

    private static final long serialVersionUID = 1L;

    @NotBlank(message = "Debtor last name is required")
    @Size(max = 100, message = "Last name must not exceed 100 characters")
    @JsonProperty("lastName")
    private String lastName;

    @NotBlank(message = "Debtor first name is required")
    @Size(max = 100, message = "First name must not exceed 100 characters")
    @JsonProperty("firstName")
    private String firstName;

    @Size(max = 100, message = "First of middle names must not exceed 100 characters")
    @JsonProperty("firstOfMiddleNames")
    private String firstOfMiddleNames;

    @NotNull(message = "Date of birth is required")
    @Past(message = "Date of birth must be in the past")
    @JsonFormat(pattern = "yyyy-MM-dd")
    @JsonProperty("dateOfBirth")
    private LocalDate dateOfBirth;

    @NotNull(message = "Debtor address is required")
    @Valid
    @JsonProperty("address")
    private Address address;
}
