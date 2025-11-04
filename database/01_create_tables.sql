-- ================================================================
-- Registration System - Table Creation Script
-- Oracle Database XE 21c
-- ================================================================

-- Enable output for debugging
SET SERVEROUTPUT ON;
SET ECHO ON;

-- Drop tables if they exist (for clean reinstall)
BEGIN
   EXECUTE IMMEDIATE 'DROP TABLE DEBTORS CASCADE CONSTRAINTS';
   DBMS_OUTPUT.PUT_LINE('Dropped DEBTORS table');
EXCEPTION
   WHEN OTHERS THEN
      IF SQLCODE != -942 THEN
         RAISE;
      END IF;
      DBMS_OUTPUT.PUT_LINE('DEBTORS table does not exist, skipping drop');
END;
/

BEGIN
   EXECUTE IMMEDIATE 'DROP TABLE SECURED_PARTIES CASCADE CONSTRAINTS';
   DBMS_OUTPUT.PUT_LINE('Dropped SECURED_PARTIES table');
EXCEPTION
   WHEN OTHERS THEN
      IF SQLCODE != -942 THEN
         RAISE;
      END IF;
      DBMS_OUTPUT.PUT_LINE('SECURED_PARTIES table does not exist, skipping drop');
END;
/

BEGIN
   EXECUTE IMMEDIATE 'DROP TABLE REGISTRATIONS CASCADE CONSTRAINTS';
   DBMS_OUTPUT.PUT_LINE('Dropped REGISTRATIONS table');
EXCEPTION
   WHEN OTHERS THEN
      IF SQLCODE != -942 THEN
         RAISE;
      END IF;
      DBMS_OUTPUT.PUT_LINE('REGISTRATIONS table does not exist, skipping drop');
END;
/

BEGIN
   EXECUTE IMMEDIATE 'DROP SEQUENCE REGISTRATION_SEQ';
   DBMS_OUTPUT.PUT_LINE('Dropped REGISTRATION_SEQ sequence');
EXCEPTION
   WHEN OTHERS THEN
      IF SQLCODE != -2289 THEN
         RAISE;
      END IF;
      DBMS_OUTPUT.PUT_LINE('REGISTRATION_SEQ sequence does not exist, skipping drop');
END;
/

BEGIN
   EXECUTE IMMEDIATE 'DROP SEQUENCE DEBTOR_SEQ';
   DBMS_OUTPUT.PUT_LINE('Dropped DEBTOR_SEQ sequence');
EXCEPTION
   WHEN OTHERS THEN
      IF SQLCODE != -2289 THEN
         RAISE;
      END IF;
      DBMS_OUTPUT.PUT_LINE('DEBTOR_SEQ sequence does not exist, skipping drop');
END;
/

BEGIN
   EXECUTE IMMEDIATE 'DROP SEQUENCE SECURED_PARTY_SEQ';
   DBMS_OUTPUT.PUT_LINE('Dropped SECURED_PARTY_SEQ sequence');
EXCEPTION
   WHEN OTHERS THEN
      IF SQLCODE != -2289 THEN
         RAISE;
      END IF;
      DBMS_OUTPUT.PUT_LINE('SECURED_PARTY_SEQ sequence does not exist, skipping drop');
END;
/

-- ================================================================
-- Create Sequences for Primary Keys
-- ================================================================

CREATE SEQUENCE REGISTRATION_SEQ
    START WITH 1
    INCREMENT BY 1
    NOCACHE
    NOCYCLE;

CREATE SEQUENCE DEBTOR_SEQ
    START WITH 1
    INCREMENT BY 1
    NOCACHE
    NOCYCLE;

CREATE SEQUENCE SECURED_PARTY_SEQ
    START WITH 1
    INCREMENT BY 1
    NOCACHE
    NOCYCLE;

DBMS_OUTPUT.PUT_LINE('Created sequences successfully');

-- ================================================================
-- Table: REGISTRATIONS
-- Stores the main registration records
-- ================================================================

CREATE TABLE REGISTRATIONS (
    REGISTRATION_ID     NUMBER(19)      PRIMARY KEY,
    PROVINCE            VARCHAR2(10)    NOT NULL,
    TYPE_OF_REGISTRATION VARCHAR2(50)   NOT NULL,
    REFERENCE           VARCHAR2(100)   NOT NULL,
    TERM_INFINITE       CHAR(1)         DEFAULT 'N' NOT NULL CHECK (TERM_INFINITE IN ('Y', 'N')),
    TERM_IN_YEARS       NUMBER(3)       NULL,
    COLLATERAL          VARCHAR2(4000)  NOT NULL,
    CREATED_DATE        TIMESTAMP       DEFAULT CURRENT_TIMESTAMP NOT NULL,
    UPDATED_DATE        TIMESTAMP       DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT CHK_TERM_LOGIC CHECK (
        (TERM_INFINITE = 'Y' AND TERM_IN_YEARS IS NULL) OR
        (TERM_INFINITE = 'N' AND TERM_IN_YEARS IS NOT NULL)
    )
);

-- Add comments to the table
COMMENT ON TABLE REGISTRATIONS IS 'Main registration records for the registration system';
COMMENT ON COLUMN REGISTRATIONS.REGISTRATION_ID IS 'Primary key - unique identifier for each registration';
COMMENT ON COLUMN REGISTRATIONS.PROVINCE IS 'Province code (e.g., ON, BC, AB)';
COMMENT ON COLUMN REGISTRATIONS.TYPE_OF_REGISTRATION IS 'Type of registration (e.g., PPSA, CBCA)';
COMMENT ON COLUMN REGISTRATIONS.REFERENCE IS 'External reference number';
COMMENT ON COLUMN REGISTRATIONS.TERM_INFINITE IS 'Y if term is infinite, N if limited term';
COMMENT ON COLUMN REGISTRATIONS.TERM_IN_YEARS IS 'Number of years for limited term (null if infinite)';
COMMENT ON COLUMN REGISTRATIONS.COLLATERAL IS 'Description of collateral';
COMMENT ON COLUMN REGISTRATIONS.CREATED_DATE IS 'Record creation timestamp';
COMMENT ON COLUMN REGISTRATIONS.UPDATED_DATE IS 'Record last update timestamp';

DBMS_OUTPUT.PUT_LINE('Created REGISTRATIONS table successfully');

-- ================================================================
-- Table: DEBTORS
-- Stores debtor information (one-to-many with REGISTRATIONS)
-- ================================================================

CREATE TABLE DEBTORS (
    DEBTOR_ID           NUMBER(19)      PRIMARY KEY,
    REGISTRATION_ID     NUMBER(19)      NOT NULL,
    LAST_NAME           VARCHAR2(100)   NOT NULL,
    FIRST_NAME          VARCHAR2(100)   NOT NULL,
    FIRST_OF_MIDDLE_NAMES VARCHAR2(100) NULL,
    DATE_OF_BIRTH       DATE            NOT NULL,
    ADDRESS_LINE1       VARCHAR2(255)   NOT NULL,
    ADDRESS_LINE2       VARCHAR2(255)   NULL,
    CREATED_DATE        TIMESTAMP       DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT FK_DEBTOR_REGISTRATION FOREIGN KEY (REGISTRATION_ID)
        REFERENCES REGISTRATIONS(REGISTRATION_ID) ON DELETE CASCADE
);

-- Add comments to the table
COMMENT ON TABLE DEBTORS IS 'Debtor information linked to registrations';
COMMENT ON COLUMN DEBTORS.DEBTOR_ID IS 'Primary key - unique identifier for each debtor';
COMMENT ON COLUMN DEBTORS.REGISTRATION_ID IS 'Foreign key to REGISTRATIONS table';
COMMENT ON COLUMN DEBTORS.LAST_NAME IS 'Debtor last name';
COMMENT ON COLUMN DEBTORS.FIRST_NAME IS 'Debtor first name';
COMMENT ON COLUMN DEBTORS.FIRST_OF_MIDDLE_NAMES IS 'Debtor middle name(s)';
COMMENT ON COLUMN DEBTORS.DATE_OF_BIRTH IS 'Debtor date of birth';
COMMENT ON COLUMN DEBTORS.ADDRESS_LINE1 IS 'Primary address line';
COMMENT ON COLUMN DEBTORS.ADDRESS_LINE2 IS 'Secondary address line (optional)';
COMMENT ON COLUMN DEBTORS.CREATED_DATE IS 'Record creation timestamp';

DBMS_OUTPUT.PUT_LINE('Created DEBTORS table successfully');

-- ================================================================
-- Table: SECURED_PARTIES
-- Stores secured party information (one-to-many with REGISTRATIONS)
-- ================================================================

CREATE TABLE SECURED_PARTIES (
    SECURED_PARTY_ID    NUMBER(19)      PRIMARY KEY,
    REGISTRATION_ID     NUMBER(19)      NOT NULL,
    ENTERPRISE_NAME     VARCHAR2(200)   NOT NULL,
    CONTACT_LAST_NAME   VARCHAR2(100)   NOT NULL,
    ADDRESS_LINE1       VARCHAR2(255)   NOT NULL,
    ADDRESS_LINE2       VARCHAR2(255)   NULL,
    CREATED_DATE        TIMESTAMP       DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT FK_SECURED_PARTY_REGISTRATION FOREIGN KEY (REGISTRATION_ID)
        REFERENCES REGISTRATIONS(REGISTRATION_ID) ON DELETE CASCADE
);

-- Add comments to the table
COMMENT ON TABLE SECURED_PARTIES IS 'Secured party information linked to registrations';
COMMENT ON COLUMN SECURED_PARTIES.SECURED_PARTY_ID IS 'Primary key - unique identifier for each secured party';
COMMENT ON COLUMN SECURED_PARTIES.REGISTRATION_ID IS 'Foreign key to REGISTRATIONS table';
COMMENT ON COLUMN SECURED_PARTIES.ENTERPRISE_NAME IS 'Name of the enterprise/organization';
COMMENT ON COLUMN SECURED_PARTIES.CONTACT_LAST_NAME IS 'Last name of contact person';
COMMENT ON COLUMN SECURED_PARTIES.ADDRESS_LINE1 IS 'Primary address line';
COMMENT ON COLUMN SECURED_PARTIES.ADDRESS_LINE2 IS 'Secondary address line (optional)';
COMMENT ON COLUMN SECURED_PARTIES.CREATED_DATE IS 'Record creation timestamp';

DBMS_OUTPUT.PUT_LINE('Created SECURED_PARTIES table successfully');

-- ================================================================
-- Verification Query
-- ================================================================

SELECT 'REGISTRATIONS' AS TABLE_NAME, COUNT(*) AS ROW_COUNT FROM REGISTRATIONS
UNION ALL
SELECT 'DEBTORS', COUNT(*) FROM DEBTORS
UNION ALL
SELECT 'SECURED_PARTIES', COUNT(*) FROM SECURED_PARTIES;

DBMS_OUTPUT.PUT_LINE('');
DBMS_OUTPUT.PUT_LINE('========================================');
DBMS_OUTPUT.PUT_LINE('Table creation completed successfully!');
DBMS_OUTPUT.PUT_LINE('========================================');

-- Show created objects
SELECT object_name, object_type, status
FROM user_objects
WHERE object_name IN ('REGISTRATIONS', 'DEBTORS', 'SECURED_PARTIES',
                      'REGISTRATION_SEQ', 'DEBTOR_SEQ', 'SECURED_PARTY_SEQ')
ORDER BY object_type, object_name;

EXIT;
