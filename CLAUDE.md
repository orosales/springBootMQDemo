# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is a Spring Boot microservices POC demonstrating asynchronous message processing with RabbitMQ and Oracle Database. The system consists of two independent services:

1. **Producer Service** (port 8084): REST API that receives registration data and publishes to RabbitMQ
2. **Consumer Service**: Batch message processor that persists data to Oracle via stored procedures

**Tech Stack:** Java 21, Spring Boot 3.2.x LTS, Maven, RabbitMQ 3.13, Oracle XE 21c, HikariCP

## Critical Architecture Patterns

### Message Flow Architecture
```
REST Client → Producer (validates) → RabbitMQ Queue → Consumer (batch of ≤100) → Oracle Stored Procedures
                                           ↓ (on failure after 3 retries)
                                    Dead Letter Queue
```

### Key Design Decisions

**Producer Service:**
- Each registration in the request array is published as a separate RabbitMQ message
- Uses `DirectExchange` with `registrations.routing.key` for routing
- Jackson configured to serialize `LocalDate` as ISO-8601 strings (not timestamps)

**Consumer Service:**
- Batch processing: Receives up to 100 messages per batch from RabbitMQ listener
- Each registration is processed in its own `@Transactional` boundary
- Uses `SimpleJdbcCall` to invoke Oracle stored procedures (not JPA/Hibernate)
- Transaction rollback on any error within a single registration
- Retry policy: 3 attempts with exponential backoff (1s, 2s, 4s)

**Database Pattern:**
- All persistence goes through PL/SQL stored procedures (INSERT_REGISTRATION, INSERT_DEBTOR, INSERT_SECURED_PARTY)
- Stored procedures return generated IDs via OUT parameters
- Parent-child relationship: REGISTRATION → DEBTORS and SECURED_PARTIES (CASCADE DELETE)
- Sequences used for primary key generation (REGISTRATION_SEQ, DEBTOR_SEQ, SECURED_PARTY_SEQ)

## Common Development Commands

### Infrastructure Management

**First-Time Setup (Recommended - Clean Start):**
```bash
# Ensure no old volumes exist
docker-compose down -v

# Start RabbitMQ and Oracle (first time takes 2-3 min for Oracle)
docker-compose up -d

# Wait for Oracle to be ready (check logs)
docker logs oracle-db | grep "DATABASE IS READY TO USE"

# The registration_user is automatically created by Docker on first startup
# Verify user exists:
docker exec -it oracle-db sqlplus system/oracle@XEPDB1 <<EOF
SELECT username, account_status FROM dba_users WHERE username = 'REGISTRATION_USER';
EXIT;
EOF

# Initialize database (run once after first start)
docker exec -i oracle-db sqlplus registration_user/registration_pass@XEPDB1 < database/01_create_tables.sql
docker exec -i oracle-db sqlplus registration_user/registration_pass@XEPDB1 < database/02_create_procedures.sql
docker exec -i oracle-db sqlplus registration_user/registration_pass@XEPDB1 < database/03_indexes.sql
```

**If User Was Not Auto-Created (Existing Volumes):**
```bash
# If you started Docker before APP_USER was configured, create user manually:
docker exec -i oracle-db sqlplus system/oracle@XEPDB1 < database/00_create_user.sql

# Then run the table/procedure/index scripts as above
```

**Stop and Cleanup:**
```bash
# Stop infrastructure (preserves data)
docker-compose down

# Full cleanup (removes all data and volumes)
docker-compose down -v
```

### Building and Running Services
```bash
# Build producer service
cd producer-service && mvn clean package

# Build consumer service
cd consumer-service && mvn clean package

# Run producer (port 8084)
cd producer-service && mvn spring-boot:run

# Run consumer
cd consumer-service && mvn spring-boot:run

# Run from JAR
java -jar producer-service/target/producer-service-1.0.0.jar
java -jar consumer-service/target/consumer-service-1.0.0.jar
```

### Testing and Monitoring
```bash
# Submit test data (10 registrations)
curl -X POST http://localhost:8084/api/registrations \
  -H "Content-Type: application/json" \
  -d @sample-data.json

# Check RabbitMQ queues
docker exec rabbitmq rabbitmqctl list_queues name messages consumers

# Query Oracle database
docker exec -it oracle-db sqlplus registration_user/registration_pass@XEPDB1
# Then: SELECT COUNT(*) FROM REGISTRATIONS;

# View consumer logs (shows batch processing)
tail -f consumer-service/logs/consumer-service.log | grep "batch"
```

### Database Reset (for development)
```bash
# Drop all tables and procedures
docker exec -i oracle-db sqlplus registration_user/registration_pass@XEPDB1 <<EOF
DROP TABLE DEBTORS CASCADE CONSTRAINTS;
DROP TABLE SECURED_PARTIES CASCADE CONSTRAINTS;
DROP TABLE REGISTRATIONS CASCADE CONSTRAINTS;
DROP SEQUENCE REGISTRATION_SEQ;
DROP SEQUENCE DEBTOR_SEQ;
DROP SEQUENCE SECURED_PARTY_SEQ;
DROP PROCEDURE INSERT_REGISTRATION;
DROP PROCEDURE INSERT_DEBTOR;
DROP PROCEDURE INSERT_SECURED_PARTY;
EXIT;
EOF

# Reinitialize
docker exec -i oracle-db sqlplus registration_user/registration_pass@XEPDB1 < database/01_create_tables.sql
docker exec -i oracle-db sqlplus registration_user/registration_pass@XEPDB1 < database/02_create_procedures.sql
docker exec -i oracle-db sqlplus registration_user/registration_pass@XEPDB1 < database/03_indexes.sql
```

## Code Architecture Details

### Package Structure
Both services follow layered architecture:
```
com.orosales.registration.{producer|consumer}
├── config/          # Spring configuration (RabbitMQ, DataSource)
├── controller/      # REST endpoints (producer only)
├── dto/model/       # Data transfer objects (no JPA entities)
├── service/         # Business logic and transaction boundaries
├── dao/             # Database access (consumer only, using SimpleJdbcCall)
└── listener/        # RabbitMQ message listeners (consumer only)
```

### Important Configuration Points

**RabbitMQ Queue Configuration:**
- Main queue: `registrations.queue` with DLX configured
- DLQ: `registrations.dlq`
- Exchange: `registrations.exchange` (DirectExchange)
- Messages sent to DLQ after 3 failed retry attempts

**Consumer Batch Configuration** (in consumer-service/application.yml):
```yaml
rabbitmq:
  listener:
    batch-size: 100
    prefetch-count: 100
```

**HikariCP Pool** (in consumer-service):
- Maximum pool size: 10 connections
- Minimum idle: 5 connections
- Auto-commit disabled (managed by Spring transactions)

### Data Model Relationships
```
Registration (1) → Debtors (N)
Registration (1) → SecuredParties (N)

Each has:
Debtor → Address (embedded)
SecuredParty → Address (embedded)
```

**Validation Rule:** If `termInfinite` is true, `termInYears` must be null; if false, `termInYears` is required.

### Transaction Boundaries

Consumer Service uses `@Transactional` at the service layer:
- `processSingleRegistration()` wraps all database calls for one registration
- If any stored procedure fails, entire registration is rolled back
- Parent registration must succeed before children (debtors/secured parties) are inserted

### Error Handling Strategy

1. Producer validates input via Jakarta Bean Validation before publishing
2. Consumer retries failed messages 3 times with exponential backoff
3. After 3 failures, message goes to `registrations.dlq`
4. All database errors trigger transaction rollback
5. Messages in DLQ can be manually reprocessed via RabbitMQ Management UI (http://localhost:15672)

## Service URLs and Credentials

- **Producer API:** http://localhost:8084/api/registrations
- **RabbitMQ Management:** http://localhost:15672 (guest/guest)
- **Oracle Database:** localhost:1521/XEPDB1 (registration_user/registration_pass)
- **Producer Actuator:** http://localhost:8084/actuator/health
- **Consumer Service:** No web endpoints (pure message-driven daemon)

## Important Files

- `sample-data.json`: 10 test registrations covering various scenarios
- `database/00_create_user.sql`: Manual user creation script (only needed if APP_USER not auto-created by Docker)
- `database/01_create_tables.sql`: Table and sequence definitions
- `database/02_create_procedures.sql`: Contains the PL/SQL stored procedures that consumer service calls
- `database/03_indexes.sql`: Performance indexes for all tables
- `producer-service/src/.../RabbitMQConfig.java`: Defines queues, exchanges, DLQ bindings
- `consumer-service/src/.../dao/RegistrationDaoImpl.java`: Shows how SimpleJdbcCall is configured for each stored procedure
- `consumer-service/src/.../listener/RegistrationMessageListener.java`: Batch message listener (max 100 per batch)

## Development Notes

- Producer and Consumer share the same domain models but in separate packages (no shared JAR)
- The consumer does NOT use JPA/Hibernate - it uses Spring JDBC with SimpleJdbcCall for stored procedures
- Batch size of 100 is configured in both RabbitMQ listener and prefetch settings
- Oracle sequences generate primary keys, not database triggers or identity columns
- Date fields use `java.time.LocalDate` and are serialized as "yyyy-MM-dd" strings
- All stored procedures use explicit COMMIT/ROLLBACK (not relying on Spring transactions for DDL)

### Database User Creation

The `gvenzl/oracle-xe` Docker image automatically creates the user specified in `APP_USER` environment variable, but **only on first startup when the Oracle data volume is empty**.

**Two scenarios:**

1. **Fresh installation** (recommended): Run `docker-compose down -v` to remove volumes, then `docker-compose up -d`. The `registration_user` will be created automatically.

2. **Existing volumes**: If you already have Oracle volumes from before `APP_USER` was configured, you must manually create the user with `database/00_create_user.sql`.

To verify if the user exists:
```bash
docker exec -it oracle-db sqlplus system/oracle@XEPDB1 -s <<< "SELECT username FROM dba_users WHERE username='REGISTRATION_USER';"
```
