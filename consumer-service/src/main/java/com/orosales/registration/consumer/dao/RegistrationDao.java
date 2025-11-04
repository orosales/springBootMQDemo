package com.orosales.registration.consumer.dao;

import com.orosales.registration.consumer.model.Debtor;
import com.orosales.registration.consumer.model.Registration;
import com.orosales.registration.consumer.model.SecuredParty;

/**
 * Data Access Object interface for Registration operations
 * Provides methods to persist registration data using Oracle stored procedures
 */
public interface RegistrationDao {

    /**
     * Insert a registration record using stored procedure
     *
     * @param registration Registration data to insert
     * @return Generated registration ID
     */
    Long insertRegistration(Registration registration);

    /**
     * Insert a debtor record using stored procedure
     *
     * @param registrationId The registration ID to link the debtor to
     * @param debtor Debtor data to insert
     * @return Generated debtor ID
     */
    Long insertDebtor(Long registrationId, Debtor debtor);

    /**
     * Insert a secured party record using stored procedure
     *
     * @param registrationId The registration ID to link the secured party to
     * @param securedParty Secured party data to insert
     * @return Generated secured party ID
     */
    Long insertSecuredParty(Long registrationId, SecuredParty securedParty);
}
