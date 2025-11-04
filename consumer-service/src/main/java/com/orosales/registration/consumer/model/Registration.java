package com.orosales.registration.consumer.model;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.io.Serializable;
import java.util.List;

/**
 * Registration domain model
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class Registration implements Serializable {

    private static final long serialVersionUID = 1L;

    private String province;
    private String typeOfRegistration;
    private String reference;
    private Boolean termInfinite;
    private Integer termInYears;
    private List<Debtor> debtors;
    private List<SecuredParty> securedParties;
    private String collateral;
}
