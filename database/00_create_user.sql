-- ================================================================
-- Registration System - User Creation Script
-- Oracle Database XE 21c
-- Purpose: Create application user when not auto-created by Docker
-- ================================================================
--
-- NOTE: This script is only needed if you started the Docker container
-- before APP_USER was configured in docker-compose.yml, or if you're
-- running Oracle without Docker.
--
-- For fresh Docker installations, the gvenzl/oracle-xe image automatically
-- creates the user specified in APP_USER environment variable.
-- ================================================================

SET SERVEROUTPUT ON;
SET ECHO ON;

-- Make sure we're in the correct pluggable database
ALTER SESSION SET CONTAINER = XEPDB1;

-- Drop user if exists (cleanup from previous attempts)
BEGIN
   EXECUTE IMMEDIATE 'DROP USER registration_user CASCADE';
   DBMS_OUTPUT.PUT_LINE('User registration_user dropped successfully');
EXCEPTION
   WHEN OTHERS THEN
      IF SQLCODE != -1918 THEN -- ORA-01918: user does not exist
         RAISE;
      END IF;
      DBMS_OUTPUT.PUT_LINE('User registration_user does not exist, skipping drop');
END;
/

-- Create the application user
CREATE USER registration_user IDENTIFIED BY registration_pass
DEFAULT TABLESPACE USERS
TEMPORARY TABLESPACE TEMP
QUOTA UNLIMITED ON USERS;

DBMS_OUTPUT.PUT_LINE('User registration_user created successfully');

-- Grant essential privileges for application operations
GRANT CONNECT TO registration_user;
GRANT RESOURCE TO registration_user;
GRANT CREATE SESSION TO registration_user;
GRANT CREATE TABLE TO registration_user;
GRANT CREATE VIEW TO registration_user;
GRANT CREATE SEQUENCE TO registration_user;
GRANT CREATE PROCEDURE TO registration_user;
GRANT CREATE TRIGGER TO registration_user;

DBMS_OUTPUT.PUT_LINE('Privileges granted to registration_user');

-- Commit changes
COMMIT;

-- Verify user creation
DBMS_OUTPUT.PUT_LINE('');
DBMS_OUTPUT.PUT_LINE('========================================');
DBMS_OUTPUT.PUT_LINE('User Verification:');
DBMS_OUTPUT.PUT_LINE('========================================');

SELECT username, account_status, default_tablespace,
       TO_CHAR(created, 'YYYY-MM-DD HH24:MI:SS') as created_date
FROM dba_users
WHERE username = 'REGISTRATION_USER';

-- Display success message
DBMS_OUTPUT.PUT_LINE('');
DBMS_OUTPUT.PUT_LINE('========================================');
DBMS_OUTPUT.PUT_LINE('User registration_user created successfully!');
DBMS_OUTPUT.PUT_LINE('Password: registration_pass');
DBMS_OUTPUT.PUT_LINE('========================================');

EXIT;
