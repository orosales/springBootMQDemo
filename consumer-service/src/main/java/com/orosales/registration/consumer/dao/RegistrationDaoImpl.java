package com.orosales.registration.consumer.dao;

import com.orosales.registration.consumer.model.Debtor;
import com.orosales.registration.consumer.model.Registration;
import com.orosales.registration.consumer.model.SecuredParty;
import oracle.jdbc.OracleTypes;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.SqlOutParameter;
import org.springframework.jdbc.core.SqlParameter;
import org.springframework.jdbc.core.simple.SimpleJdbcCall;
import org.springframework.stereotype.Repository;

import javax.sql.DataSource;
import java.sql.Date;
import java.sql.Types;
import java.util.HashMap;
import java.util.Map;

/**
 * Implementation of RegistrationDao using SimpleJdbcCall
 * Optimized for calling Oracle stored procedures
 */
@Repository
public class RegistrationDaoImpl implements RegistrationDao {

    private static final Logger logger = LoggerFactory.getLogger(RegistrationDaoImpl.class);

    private final SimpleJdbcCall insertRegistrationCall;
    private final SimpleJdbcCall insertDebtorCall;
    private final SimpleJdbcCall insertSecuredPartyCall;

    /**
     * Constructor - Initialize SimpleJdbcCall instances for each stored procedure
     */
    public RegistrationDaoImpl(DataSource dataSource) {
        JdbcTemplate jdbcTemplate = new JdbcTemplate(dataSource);

        // Initialize INSERT_REGISTRATION procedure call
        this.insertRegistrationCall = new SimpleJdbcCall(jdbcTemplate)
                .withProcedureName("INSERT_REGISTRATION")
                .declareParameters(
                        new SqlParameter("p_province", Types.VARCHAR),
                        new SqlParameter("p_type_of_registration", Types.VARCHAR),
                        new SqlParameter("p_reference", Types.VARCHAR),
                        new SqlParameter("p_term_infinite", Types.CHAR),
                        new SqlParameter("p_term_in_years", Types.NUMERIC),
                        new SqlParameter("p_collateral", Types.VARCHAR),
                        new SqlOutParameter("p_registration_id", Types.NUMERIC)
                );

        // Initialize INSERT_DEBTOR procedure call
        this.insertDebtorCall = new SimpleJdbcCall(jdbcTemplate)
                .withProcedureName("INSERT_DEBTOR")
                .declareParameters(
                        new SqlParameter("p_registration_id", Types.NUMERIC),
                        new SqlParameter("p_last_name", Types.VARCHAR),
                        new SqlParameter("p_first_name", Types.VARCHAR),
                        new SqlParameter("p_first_of_middle_names", Types.VARCHAR),
                        new SqlParameter("p_date_of_birth", Types.DATE),
                        new SqlParameter("p_address_line1", Types.VARCHAR),
                        new SqlParameter("p_address_line2", Types.VARCHAR),
                        new SqlOutParameter("p_debtor_id", Types.NUMERIC)
                );

        // Initialize INSERT_SECURED_PARTY procedure call
        this.insertSecuredPartyCall = new SimpleJdbcCall(jdbcTemplate)
                .withProcedureName("INSERT_SECURED_PARTY")
                .declareParameters(
                        new SqlParameter("p_registration_id", Types.NUMERIC),
                        new SqlParameter("p_enterprise_name", Types.VARCHAR),
                        new SqlParameter("p_contact_last_name", Types.VARCHAR),
                        new SqlParameter("p_address_line1", Types.VARCHAR),
                        new SqlParameter("p_address_line2", Types.VARCHAR),
                        new SqlOutParameter("p_secured_party_id", Types.NUMERIC)
                );

        logger.info("RegistrationDao initialized with SimpleJdbcCall for stored procedures");
    }

    @Override
    public Long insertRegistration(Registration registration) {
        logger.debug("Calling INSERT_REGISTRATION stored procedure for reference: {}",
                registration.getReference());

        try {
            Map<String, Object> inParams = new HashMap<>();
            inParams.put("p_province", registration.getProvince());
            inParams.put("p_type_of_registration", registration.getTypeOfRegistration());
            inParams.put("p_reference", registration.getReference());
            inParams.put("p_term_infinite", registration.getTermInfinite() ? "Y" : "N");
            inParams.put("p_term_in_years", registration.getTermInYears());
            inParams.put("p_collateral", registration.getCollateral());

            Map<String, Object> result = insertRegistrationCall.execute(inParams);
            Long registrationId = ((Number) result.get("p_registration_id")).longValue();

            logger.info("Successfully inserted registration with ID: {} for reference: {}",
                    registrationId, registration.getReference());

            return registrationId;

        } catch (Exception e) {
            logger.error("Error inserting registration for reference: {}",
                    registration.getReference(), e);
            throw new RuntimeException("Failed to insert registration: " + e.getMessage(), e);
        }
    }

    @Override
    public Long insertDebtor(Long registrationId, Debtor debtor) {
        logger.debug("Calling INSERT_DEBTOR stored procedure for registration ID: {}",
                registrationId);

        try {
            Map<String, Object> inParams = new HashMap<>();
            inParams.put("p_registration_id", registrationId);
            inParams.put("p_last_name", debtor.getLastName());
            inParams.put("p_first_name", debtor.getFirstName());
            inParams.put("p_first_of_middle_names", debtor.getFirstOfMiddleNames());
            inParams.put("p_date_of_birth", Date.valueOf(debtor.getDateOfBirth()));
            inParams.put("p_address_line1", debtor.getAddress().getLine1());
            inParams.put("p_address_line2", debtor.getAddress().getLine2());

            Map<String, Object> result = insertDebtorCall.execute(inParams);
            Long debtorId = ((Number) result.get("p_debtor_id")).longValue();

            logger.debug("Successfully inserted debtor with ID: {} for registration ID: {}",
                    debtorId, registrationId);

            return debtorId;

        } catch (Exception e) {
            logger.error("Error inserting debtor for registration ID: {}", registrationId, e);
            throw new RuntimeException("Failed to insert debtor: " + e.getMessage(), e);
        }
    }

    @Override
    public Long insertSecuredParty(Long registrationId, SecuredParty securedParty) {
        logger.debug("Calling INSERT_SECURED_PARTY stored procedure for registration ID: {}",
                registrationId);

        try {
            Map<String, Object> inParams = new HashMap<>();
            inParams.put("p_registration_id", registrationId);
            inParams.put("p_enterprise_name", securedParty.getEnterpriseName());
            inParams.put("p_contact_last_name", securedParty.getContactLastName());
            inParams.put("p_address_line1", securedParty.getAddress().getLine1());
            inParams.put("p_address_line2", securedParty.getAddress().getLine2());

            Map<String, Object> result = insertSecuredPartyCall.execute(inParams);
            Long securedPartyId = ((Number) result.get("p_secured_party_id")).longValue();

            logger.debug("Successfully inserted secured party with ID: {} for registration ID: {}",
                    securedPartyId, registrationId);

            return securedPartyId;

        } catch (Exception e) {
            logger.error("Error inserting secured party for registration ID: {}",
                    registrationId, e);
            throw new RuntimeException("Failed to insert secured party: " + e.getMessage(), e);
        }
    }
}
