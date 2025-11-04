-- ================================================================
-- Registration System - Stored Procedures
-- Oracle Database XE 21c
-- ================================================================

SET SERVEROUTPUT ON;
SET ECHO ON;

-- Drop existing procedures if they exist
BEGIN
   EXECUTE IMMEDIATE 'DROP PROCEDURE INSERT_REGISTRATION';
   DBMS_OUTPUT.PUT_LINE('Dropped INSERT_REGISTRATION procedure');
EXCEPTION
   WHEN OTHERS THEN
      IF SQLCODE != -4043 THEN
         RAISE;
      END IF;
      DBMS_OUTPUT.PUT_LINE('INSERT_REGISTRATION procedure does not exist, skipping drop');
END;
/

BEGIN
   EXECUTE IMMEDIATE 'DROP PROCEDURE INSERT_DEBTOR';
   DBMS_OUTPUT.PUT_LINE('Dropped INSERT_DEBTOR procedure');
EXCEPTION
   WHEN OTHERS THEN
      IF SQLCODE != -4043 THEN
         RAISE;
      END IF;
      DBMS_OUTPUT.PUT_LINE('INSERT_DEBTOR procedure does not exist, skipping drop');
END;
/

BEGIN
   EXECUTE IMMEDIATE 'DROP PROCEDURE INSERT_SECURED_PARTY';
   DBMS_OUTPUT.PUT_LINE('Dropped INSERT_SECURED_PARTY procedure');
EXCEPTION
   WHEN OTHERS THEN
      IF SQLCODE != -4043 THEN
         RAISE;
      END IF;
      DBMS_OUTPUT.PUT_LINE('INSERT_SECURED_PARTY procedure does not exist, skipping drop');
END;
/

-- ================================================================
-- Procedure: INSERT_REGISTRATION
-- Purpose: Insert a registration record and return the generated ID
-- ================================================================

CREATE OR REPLACE PROCEDURE INSERT_REGISTRATION (
    p_province              IN  VARCHAR2,
    p_type_of_registration  IN  VARCHAR2,
    p_reference             IN  VARCHAR2,
    p_term_infinite         IN  CHAR,
    p_term_in_years         IN  NUMBER,
    p_collateral            IN  VARCHAR2,
    p_registration_id       OUT NUMBER
)
IS
    v_error_message VARCHAR2(4000);
BEGIN
    -- Input validation
    IF p_province IS NULL OR LENGTH(TRIM(p_province)) = 0 THEN
        RAISE_APPLICATION_ERROR(-20001, 'Province cannot be null or empty');
    END IF;

    IF p_type_of_registration IS NULL OR LENGTH(TRIM(p_type_of_registration)) = 0 THEN
        RAISE_APPLICATION_ERROR(-20002, 'Type of registration cannot be null or empty');
    END IF;

    IF p_reference IS NULL OR LENGTH(TRIM(p_reference)) = 0 THEN
        RAISE_APPLICATION_ERROR(-20003, 'Reference cannot be null or empty');
    END IF;

    IF p_collateral IS NULL OR LENGTH(TRIM(p_collateral)) = 0 THEN
        RAISE_APPLICATION_ERROR(-20004, 'Collateral cannot be null or empty');
    END IF;

    IF p_term_infinite NOT IN ('Y', 'N') THEN
        RAISE_APPLICATION_ERROR(-20005, 'Term infinite must be Y or N');
    END IF;

    -- Validate term logic
    IF p_term_infinite = 'Y' AND p_term_in_years IS NOT NULL THEN
        RAISE_APPLICATION_ERROR(-20006, 'Term in years must be null when term is infinite');
    END IF;

    IF p_term_infinite = 'N' AND (p_term_in_years IS NULL OR p_term_in_years <= 0) THEN
        RAISE_APPLICATION_ERROR(-20007, 'Term in years must be a positive number when term is not infinite');
    END IF;

    -- Get next sequence value
    SELECT REGISTRATION_SEQ.NEXTVAL INTO p_registration_id FROM DUAL;

    -- Insert the registration
    INSERT INTO REGISTRATIONS (
        REGISTRATION_ID,
        PROVINCE,
        TYPE_OF_REGISTRATION,
        REFERENCE,
        TERM_INFINITE,
        TERM_IN_YEARS,
        COLLATERAL,
        CREATED_DATE,
        UPDATED_DATE
    ) VALUES (
        p_registration_id,
        UPPER(TRIM(p_province)),
        UPPER(TRIM(p_type_of_registration)),
        TRIM(p_reference),
        p_term_infinite,
        p_term_in_years,
        TRIM(p_collateral),
        CURRENT_TIMESTAMP,
        CURRENT_TIMESTAMP
    );

    COMMIT;

    DBMS_OUTPUT.PUT_LINE('Successfully inserted registration with ID: ' || p_registration_id);

EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        v_error_message := 'Error in INSERT_REGISTRATION: ' || SQLERRM;
        DBMS_OUTPUT.PUT_LINE(v_error_message);
        RAISE_APPLICATION_ERROR(-20100, v_error_message);
END INSERT_REGISTRATION;
/

-- ================================================================
-- Procedure: INSERT_DEBTOR
-- Purpose: Insert a debtor record linked to a registration
-- ================================================================

CREATE OR REPLACE PROCEDURE INSERT_DEBTOR (
    p_registration_id       IN  NUMBER,
    p_last_name             IN  VARCHAR2,
    p_first_name            IN  VARCHAR2,
    p_first_of_middle_names IN  VARCHAR2,
    p_date_of_birth         IN  DATE,
    p_address_line1         IN  VARCHAR2,
    p_address_line2         IN  VARCHAR2,
    p_debtor_id             OUT NUMBER
)
IS
    v_error_message VARCHAR2(4000);
    v_registration_exists NUMBER;
BEGIN
    -- Input validation
    IF p_registration_id IS NULL THEN
        RAISE_APPLICATION_ERROR(-20011, 'Registration ID cannot be null');
    END IF;

    -- Check if registration exists
    SELECT COUNT(*) INTO v_registration_exists
    FROM REGISTRATIONS
    WHERE REGISTRATION_ID = p_registration_id;

    IF v_registration_exists = 0 THEN
        RAISE_APPLICATION_ERROR(-20012, 'Registration ID ' || p_registration_id || ' does not exist');
    END IF;

    IF p_last_name IS NULL OR LENGTH(TRIM(p_last_name)) = 0 THEN
        RAISE_APPLICATION_ERROR(-20013, 'Last name cannot be null or empty');
    END IF;

    IF p_first_name IS NULL OR LENGTH(TRIM(p_first_name)) = 0 THEN
        RAISE_APPLICATION_ERROR(-20014, 'First name cannot be null or empty');
    END IF;

    IF p_date_of_birth IS NULL THEN
        RAISE_APPLICATION_ERROR(-20015, 'Date of birth cannot be null');
    END IF;

    IF p_date_of_birth > SYSDATE THEN
        RAISE_APPLICATION_ERROR(-20016, 'Date of birth cannot be in the future');
    END IF;

    IF p_address_line1 IS NULL OR LENGTH(TRIM(p_address_line1)) = 0 THEN
        RAISE_APPLICATION_ERROR(-20017, 'Address line 1 cannot be null or empty');
    END IF;

    -- Get next sequence value
    SELECT DEBTOR_SEQ.NEXTVAL INTO p_debtor_id FROM DUAL;

    -- Insert the debtor
    INSERT INTO DEBTORS (
        DEBTOR_ID,
        REGISTRATION_ID,
        LAST_NAME,
        FIRST_NAME,
        FIRST_OF_MIDDLE_NAMES,
        DATE_OF_BIRTH,
        ADDRESS_LINE1,
        ADDRESS_LINE2,
        CREATED_DATE
    ) VALUES (
        p_debtor_id,
        p_registration_id,
        TRIM(p_last_name),
        TRIM(p_first_name),
        TRIM(p_first_of_middle_names),
        p_date_of_birth,
        TRIM(p_address_line1),
        TRIM(p_address_line2),
        CURRENT_TIMESTAMP
    );

    COMMIT;

    DBMS_OUTPUT.PUT_LINE('Successfully inserted debtor with ID: ' || p_debtor_id ||
                         ' for registration ID: ' || p_registration_id);

EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        v_error_message := 'Error in INSERT_DEBTOR: ' || SQLERRM;
        DBMS_OUTPUT.PUT_LINE(v_error_message);
        RAISE_APPLICATION_ERROR(-20110, v_error_message);
END INSERT_DEBTOR;
/

-- ================================================================
-- Procedure: INSERT_SECURED_PARTY
-- Purpose: Insert a secured party record linked to a registration
-- ================================================================

CREATE OR REPLACE PROCEDURE INSERT_SECURED_PARTY (
    p_registration_id       IN  NUMBER,
    p_enterprise_name       IN  VARCHAR2,
    p_contact_last_name     IN  VARCHAR2,
    p_address_line1         IN  VARCHAR2,
    p_address_line2         IN  VARCHAR2,
    p_secured_party_id      OUT NUMBER
)
IS
    v_error_message VARCHAR2(4000);
    v_registration_exists NUMBER;
BEGIN
    -- Input validation
    IF p_registration_id IS NULL THEN
        RAISE_APPLICATION_ERROR(-20021, 'Registration ID cannot be null');
    END IF;

    -- Check if registration exists
    SELECT COUNT(*) INTO v_registration_exists
    FROM REGISTRATIONS
    WHERE REGISTRATION_ID = p_registration_id;

    IF v_registration_exists = 0 THEN
        RAISE_APPLICATION_ERROR(-20022, 'Registration ID ' || p_registration_id || ' does not exist');
    END IF;

    IF p_enterprise_name IS NULL OR LENGTH(TRIM(p_enterprise_name)) = 0 THEN
        RAISE_APPLICATION_ERROR(-20023, 'Enterprise name cannot be null or empty');
    END IF;

    IF p_contact_last_name IS NULL OR LENGTH(TRIM(p_contact_last_name)) = 0 THEN
        RAISE_APPLICATION_ERROR(-20024, 'Contact last name cannot be null or empty');
    END IF;

    IF p_address_line1 IS NULL OR LENGTH(TRIM(p_address_line1)) = 0 THEN
        RAISE_APPLICATION_ERROR(-20025, 'Address line 1 cannot be null or empty');
    END IF;

    -- Get next sequence value
    SELECT SECURED_PARTY_SEQ.NEXTVAL INTO p_secured_party_id FROM DUAL;

    -- Insert the secured party
    INSERT INTO SECURED_PARTIES (
        SECURED_PARTY_ID,
        REGISTRATION_ID,
        ENTERPRISE_NAME,
        CONTACT_LAST_NAME,
        ADDRESS_LINE1,
        ADDRESS_LINE2,
        CREATED_DATE
    ) VALUES (
        p_secured_party_id,
        p_registration_id,
        TRIM(p_enterprise_name),
        TRIM(p_contact_last_name),
        TRIM(p_address_line1),
        TRIM(p_address_line2),
        CURRENT_TIMESTAMP
    );

    COMMIT;

    DBMS_OUTPUT.PUT_LINE('Successfully inserted secured party with ID: ' || p_secured_party_id ||
                         ' for registration ID: ' || p_registration_id);

EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        v_error_message := 'Error in INSERT_SECURED_PARTY: ' || SQLERRM;
        DBMS_OUTPUT.PUT_LINE(v_error_message);
        RAISE_APPLICATION_ERROR(-20120, v_error_message);
END INSERT_SECURED_PARTY;
/

-- ================================================================
-- Verify Procedures
-- ================================================================

DBMS_OUTPUT.PUT_LINE('');
DBMS_OUTPUT.PUT_LINE('========================================');
DBMS_OUTPUT.PUT_LINE('Stored procedures created successfully!');
DBMS_OUTPUT.PUT_LINE('========================================');

-- Show created procedures
SELECT object_name, object_type, status
FROM user_objects
WHERE object_type = 'PROCEDURE'
  AND object_name IN ('INSERT_REGISTRATION', 'INSERT_DEBTOR', 'INSERT_SECURED_PARTY')
ORDER BY object_name;

-- Display procedure details
SELECT object_name,
       procedure_name,
       object_type
FROM user_procedures
WHERE object_name IN ('INSERT_REGISTRATION', 'INSERT_DEBTOR', 'INSERT_SECURED_PARTY')
ORDER BY object_name;

EXIT;
