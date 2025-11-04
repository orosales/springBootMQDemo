package com.orosales.registration.consumer.model;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.io.Serializable;

/**
 * Secured Party domain model
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class SecuredParty implements Serializable {

    private static final long serialVersionUID = 1L;

    private String enterpriseName;
    private String contactLastName;
    private Address address;
}
