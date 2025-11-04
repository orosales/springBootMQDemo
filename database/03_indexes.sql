-- ================================================================
-- Registration System - Index Creation Script
-- Oracle Database XE 21c
-- Purpose: Create indexes for performance optimization
-- ================================================================

SET SERVEROUTPUT ON;
SET ECHO ON;

-- ================================================================
-- Drop existing indexes if they exist
-- ================================================================

BEGIN
   EXECUTE IMMEDIATE 'DROP INDEX IDX_REG_REFERENCE';
   DBMS_OUTPUT.PUT_LINE('Dropped IDX_REG_REFERENCE index');
EXCEPTION
   WHEN OTHERS THEN
      IF SQLCODE != -1418 THEN
         RAISE;
      END IF;
      DBMS_OUTPUT.PUT_LINE('IDX_REG_REFERENCE index does not exist, skipping drop');
END;
/

BEGIN
   EXECUTE IMMEDIATE 'DROP INDEX IDX_REG_PROVINCE';
   DBMS_OUTPUT.PUT_LINE('Dropped IDX_REG_PROVINCE index');
EXCEPTION
   WHEN OTHERS THEN
      IF SQLCODE != -1418 THEN
         RAISE;
      END IF;
      DBMS_OUTPUT.PUT_LINE('IDX_REG_PROVINCE index does not exist, skipping drop');
END;
/

BEGIN
   EXECUTE IMMEDIATE 'DROP INDEX IDX_REG_TYPE';
   DBMS_OUTPUT.PUT_LINE('Dropped IDX_REG_TYPE index');
EXCEPTION
   WHEN OTHERS THEN
      IF SQLCODE != -1418 THEN
         RAISE;
      END IF;
      DBMS_OUTPUT.PUT_LINE('IDX_REG_TYPE index does not exist, skipping drop');
END;
/

BEGIN
   EXECUTE IMMEDIATE 'DROP INDEX IDX_REG_CREATED_DATE';
   DBMS_OUTPUT.PUT_LINE('Dropped IDX_REG_CREATED_DATE index');
EXCEPTION
   WHEN OTHERS THEN
      IF SQLCODE != -1418 THEN
         RAISE;
      END IF;
      DBMS_OUTPUT.PUT_LINE('IDX_REG_CREATED_DATE index does not exist, skipping drop');
END;
/

BEGIN
   EXECUTE IMMEDIATE 'DROP INDEX IDX_DEBTOR_REG_ID';
   DBMS_OUTPUT.PUT_LINE('Dropped IDX_DEBTOR_REG_ID index');
EXCEPTION
   WHEN OTHERS THEN
      IF SQLCODE != -1418 THEN
         RAISE;
      END IF;
      DBMS_OUTPUT.PUT_LINE('IDX_DEBTOR_REG_ID index does not exist, skipping drop');
END;
/

BEGIN
   EXECUTE IMMEDIATE 'DROP INDEX IDX_DEBTOR_NAME';
   DBMS_OUTPUT.PUT_LINE('Dropped IDX_DEBTOR_NAME index');
EXCEPTION
   WHEN OTHERS THEN
      IF SQLCODE != -1418 THEN
         RAISE;
      END IF;
      DBMS_OUTPUT.PUT_LINE('IDX_DEBTOR_NAME index does not exist, skipping drop');
END;
/

BEGIN
   EXECUTE IMMEDIATE 'DROP INDEX IDX_DEBTOR_DOB';
   DBMS_OUTPUT.PUT_LINE('Dropped IDX_DEBTOR_DOB index');
EXCEPTION
   WHEN OTHERS THEN
      IF SQLCODE != -1418 THEN
         RAISE;
      END IF;
      DBMS_OUTPUT.PUT_LINE('IDX_DEBTOR_DOB index does not exist, skipping drop');
END;
/

BEGIN
   EXECUTE IMMEDIATE 'DROP INDEX IDX_SECURED_PARTY_REG_ID';
   DBMS_OUTPUT.PUT_LINE('Dropped IDX_SECURED_PARTY_REG_ID index');
EXCEPTION
   WHEN OTHERS THEN
      IF SQLCODE != -1418 THEN
         RAISE;
      END IF;
      DBMS_OUTPUT.PUT_LINE('IDX_SECURED_PARTY_REG_ID index does not exist, skipping drop');
END;
/

BEGIN
   EXECUTE IMMEDIATE 'DROP INDEX IDX_SECURED_PARTY_NAME';
   DBMS_OUTPUT.PUT_LINE('Dropped IDX_SECURED_PARTY_NAME index');
EXCEPTION
   WHEN OTHERS THEN
      IF SQLCODE != -1418 THEN
         RAISE;
      END IF;
      DBMS_OUTPUT.PUT_LINE('IDX_SECURED_PARTY_NAME index does not exist, skipping drop');
END;
/

-- ================================================================
-- REGISTRATIONS Table Indexes
-- ================================================================

-- Index on REFERENCE column (frequently used for lookups)
CREATE INDEX IDX_REG_REFERENCE ON REGISTRATIONS(REFERENCE);
DBMS_OUTPUT.PUT_LINE('Created index: IDX_REG_REFERENCE on REGISTRATIONS(REFERENCE)');

-- Index on PROVINCE column (for filtering by province)
CREATE INDEX IDX_REG_PROVINCE ON REGISTRATIONS(PROVINCE);
DBMS_OUTPUT.PUT_LINE('Created index: IDX_REG_PROVINCE on REGISTRATIONS(PROVINCE)');

-- Index on TYPE_OF_REGISTRATION column (for filtering by type)
CREATE INDEX IDX_REG_TYPE ON REGISTRATIONS(TYPE_OF_REGISTRATION);
DBMS_OUTPUT.PUT_LINE('Created index: IDX_REG_TYPE on REGISTRATIONS(TYPE_OF_REGISTRATION)');

-- Index on CREATED_DATE column (for date range queries and ordering)
CREATE INDEX IDX_REG_CREATED_DATE ON REGISTRATIONS(CREATED_DATE DESC);
DBMS_OUTPUT.PUT_LINE('Created index: IDX_REG_CREATED_DATE on REGISTRATIONS(CREATED_DATE)');

-- ================================================================
-- DEBTORS Table Indexes
-- ================================================================

-- Index on REGISTRATION_ID (foreign key) - improves join performance
CREATE INDEX IDX_DEBTOR_REG_ID ON DEBTORS(REGISTRATION_ID);
DBMS_OUTPUT.PUT_LINE('Created index: IDX_DEBTOR_REG_ID on DEBTORS(REGISTRATION_ID)');

-- Composite index on name fields (for name-based searches)
CREATE INDEX IDX_DEBTOR_NAME ON DEBTORS(LAST_NAME, FIRST_NAME);
DBMS_OUTPUT.PUT_LINE('Created index: IDX_DEBTOR_NAME on DEBTORS(LAST_NAME, FIRST_NAME)');

-- Index on DATE_OF_BIRTH (for DOB-based queries)
CREATE INDEX IDX_DEBTOR_DOB ON DEBTORS(DATE_OF_BIRTH);
DBMS_OUTPUT.PUT_LINE('Created index: IDX_DEBTOR_DOB on DEBTORS(DATE_OF_BIRTH)');

-- ================================================================
-- SECURED_PARTIES Table Indexes
-- ================================================================

-- Index on REGISTRATION_ID (foreign key) - improves join performance
CREATE INDEX IDX_SECURED_PARTY_REG_ID ON SECURED_PARTIES(REGISTRATION_ID);
DBMS_OUTPUT.PUT_LINE('Created index: IDX_SECURED_PARTY_REG_ID on SECURED_PARTIES(REGISTRATION_ID)');

-- Index on ENTERPRISE_NAME (for company name searches)
CREATE INDEX IDX_SECURED_PARTY_NAME ON SECURED_PARTIES(ENTERPRISE_NAME);
DBMS_OUTPUT.PUT_LINE('Created index: IDX_SECURED_PARTY_NAME on SECURED_PARTIES(ENTERPRISE_NAME)');

-- ================================================================
-- Gather Statistics for Better Query Optimization
-- ================================================================

BEGIN
    DBMS_STATS.GATHER_TABLE_STATS(
        ownname => USER,
        tabname => 'REGISTRATIONS',
        estimate_percent => DBMS_STATS.AUTO_SAMPLE_SIZE,
        method_opt => 'FOR ALL COLUMNS SIZE AUTO',
        cascade => TRUE
    );
    DBMS_OUTPUT.PUT_LINE('Gathered statistics for REGISTRATIONS table');
END;
/

BEGIN
    DBMS_STATS.GATHER_TABLE_STATS(
        ownname => USER,
        tabname => 'DEBTORS',
        estimate_percent => DBMS_STATS.AUTO_SAMPLE_SIZE,
        method_opt => 'FOR ALL COLUMNS SIZE AUTO',
        cascade => TRUE
    );
    DBMS_OUTPUT.PUT_LINE('Gathered statistics for DEBTORS table');
END;
/

BEGIN
    DBMS_STATS.GATHER_TABLE_STATS(
        ownname => USER,
        tabname => 'SECURED_PARTIES',
        estimate_percent => DBMS_STATS.AUTO_SAMPLE_SIZE,
        method_opt => 'FOR ALL COLUMNS SIZE AUTO',
        cascade => TRUE
    );
    DBMS_OUTPUT.PUT_LINE('Gathered statistics for SECURED_PARTIES table');
END;
/

-- ================================================================
-- Verification: Display Created Indexes
-- ================================================================

DBMS_OUTPUT.PUT_LINE('');
DBMS_OUTPUT.PUT_LINE('========================================');
DBMS_OUTPUT.PUT_LINE('Index creation completed successfully!');
DBMS_OUTPUT.PUT_LINE('========================================');
DBMS_OUTPUT.PUT_LINE('');

-- Show all indexes on our tables
SELECT
    table_name,
    index_name,
    uniqueness,
    status
FROM user_indexes
WHERE table_name IN ('REGISTRATIONS', 'DEBTORS', 'SECURED_PARTIES')
ORDER BY table_name, index_name;

-- Show index columns
SELECT
    ic.table_name,
    ic.index_name,
    ic.column_name,
    ic.column_position,
    ic.descend
FROM user_ind_columns ic
WHERE ic.table_name IN ('REGISTRATIONS', 'DEBTORS', 'SECURED_PARTIES')
ORDER BY ic.table_name, ic.index_name, ic.column_position;

-- ================================================================
-- Index Usage Recommendations
-- ================================================================

DBMS_OUTPUT.PUT_LINE('');
DBMS_OUTPUT.PUT_LINE('========================================');
DBMS_OUTPUT.PUT_LINE('INDEX USAGE RECOMMENDATIONS:');
DBMS_OUTPUT.PUT_LINE('========================================');
DBMS_OUTPUT.PUT_LINE('');
DBMS_OUTPUT.PUT_LINE('1. IDX_REG_REFERENCE: Use for queries filtering by reference number');
DBMS_OUTPUT.PUT_LINE('   Example: SELECT * FROM REGISTRATIONS WHERE REFERENCE = ''REF-001''');
DBMS_OUTPUT.PUT_LINE('');
DBMS_OUTPUT.PUT_LINE('2. IDX_REG_PROVINCE: Use for queries filtering by province');
DBMS_OUTPUT.PUT_LINE('   Example: SELECT * FROM REGISTRATIONS WHERE PROVINCE = ''ON''');
DBMS_OUTPUT.PUT_LINE('');
DBMS_OUTPUT.PUT_LINE('3. IDX_REG_TYPE: Use for queries filtering by registration type');
DBMS_OUTPUT.PUT_LINE('   Example: SELECT * FROM REGISTRATIONS WHERE TYPE_OF_REGISTRATION = ''PPSA''');
DBMS_OUTPUT.PUT_LINE('');
DBMS_OUTPUT.PUT_LINE('4. IDX_REG_CREATED_DATE: Use for date range queries and sorting');
DBMS_OUTPUT.PUT_LINE('   Example: SELECT * FROM REGISTRATIONS ORDER BY CREATED_DATE DESC');
DBMS_OUTPUT.PUT_LINE('');
DBMS_OUTPUT.PUT_LINE('5. IDX_DEBTOR_REG_ID: Automatically used for joins');
DBMS_OUTPUT.PUT_LINE('   Example: SELECT * FROM REGISTRATIONS r JOIN DEBTORS d ON r.REGISTRATION_ID = d.REGISTRATION_ID');
DBMS_OUTPUT.PUT_LINE('');
DBMS_OUTPUT.PUT_LINE('6. IDX_DEBTOR_NAME: Use for debtor name searches');
DBMS_OUTPUT.PUT_LINE('   Example: SELECT * FROM DEBTORS WHERE LAST_NAME = ''Smith''');
DBMS_OUTPUT.PUT_LINE('');
DBMS_OUTPUT.PUT_LINE('7. IDX_SECURED_PARTY_REG_ID: Automatically used for joins');
DBMS_OUTPUT.PUT_LINE('');
DBMS_OUTPUT.PUT_LINE('8. IDX_SECURED_PARTY_NAME: Use for secured party name searches');
DBMS_OUTPUT.PUT_LINE('   Example: SELECT * FROM SECURED_PARTIES WHERE ENTERPRISE_NAME = ''ABC Bank''');
DBMS_OUTPUT.PUT_LINE('');

EXIT;
