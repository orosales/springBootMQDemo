# Spring Boot Microservices POC - Registration System

A proof-of-concept microservices application demonstrating asynchronous message processing using Spring Boot, RabbitMQ, and Oracle Database.

## Architecture Overview

This POC implements a registration processing system with the following components:

```
┌─────────────────┐      ┌──────────────┐      ┌──────────────────┐      ┌──────────────┐
│   REST Client   │─────▶│   Producer   │─────▶│    RabbitMQ      │─────▶│   Consumer   │
│                 │      │   Service    │      │   (Message Bus)  │      │   Service    │
└─────────────────┘      └──────────────┘      └──────────────────┘      └──────┬───────┘
                               ▲                                                  │
                               │                                                  ▼
                         [Port 8084]                                    ┌─────────────────┐
                                                                         │   Oracle DB     │
                                                                         │  (XE 21c Free)  │
                                                                         └─────────────────┘
```

### Components

1. **Producer Service** - REST API that receives registration data and publishes to RabbitMQ
2. **Consumer Service** - Processes messages from RabbitMQ and persists to Oracle DB using stored procedures
3. **RabbitMQ** - Message broker with management console
4. **Oracle Database** - Data persistence layer (XE 21c)

## Technology Stack

- **Java**: 21
- **Spring Boot**: 3.2.x (LTS)
- **Build Tool**: Maven
- **Message Broker**: RabbitMQ 3.13
- **Database**: Oracle XE 21c (Free Edition)
- **Connection Pool**: HikariCP
- **Containerization**: Docker & Docker Compose

## Prerequisites

- Docker Desktop or Docker Engine (20.10+)
- Docker Compose (v2.0+)
- Java 21 JDK (for local development)
- Maven 3.9+ (for local development)
- At least 4GB RAM available for Docker containers

## Quick Start

### 1. Start Infrastructure (RabbitMQ + Oracle DB)

```bash
# Start all infrastructure services
docker-compose up -d

# Wait for Oracle DB to be ready (takes ~2-3 minutes on first start)
docker-compose logs -f oracle-db

# Initialize database (run once)
docker exec -i oracle-db sqlplus system/oracle@XEPDB1 < database/01_create_tables.sql
docker exec -i oracle-db sqlplus system/oracle@XEPDB1 < database/02_create_procedures.sql
docker exec -i oracle-db sqlplus system/oracle@XEPDB1 < database/03_indexes.sql
```

**Service URLs:**
- RabbitMQ Management: http://localhost:15672 (guest/guest)
- Oracle DB: localhost:1521/XEPDB1 (system/oracle)

### 2. Build and Run Services

#### Option A: Run with Maven (Development)

```bash
# Terminal 1 - Start Producer Service
cd producer-service
mvn spring-boot:run

# Terminal 2 - Start Consumer Service
cd consumer-service
mvn spring-boot:run
```

#### Option B: Build JAR and Run

```bash
# Build both services
cd producer-service && mvn clean package && cd ..
cd consumer-service && mvn clean package && cd ..

# Run Producer Service
java -jar producer-service/target/producer-service-1.0.0.jar

# Run Consumer Service (in another terminal)
java -jar consumer-service/target/consumer-service-1.0.0.jar
```

### 3. Test the System

#### Send Sample Registration Data

```bash
# Send the sample data to the producer service
curl -X POST http://localhost:8084/api/registrations \
  -H "Content-Type: application/json" \
  -d @sample-data.json

# Expected response:
# {"message": "10 registrations accepted for processing", "count": 10}
```

#### Monitor Processing

```bash
# Watch RabbitMQ queues
# Open browser: http://localhost:15672/#/queues

# Check consumer service logs
docker-compose logs -f consumer-service

# Query processed registrations in Oracle
docker exec -it oracle-db sqlplus system/oracle@XEPDB1
SQL> SELECT COUNT(*) FROM REGISTRATIONS;
SQL> SELECT * FROM REGISTRATIONS WHERE ROWNUM <= 5;
```

## Project Structure

```
proof_concept_SpringBoot_MQ/
├── producer-service/               # REST API Service
│   ├── src/main/java/com/orosales/registration/producer/
│   │   ├── ProducerServiceApplication.java
│   │   ├── config/
│   │   │   └── RabbitMQConfig.java
│   │   ├── controller/
│   │   │   └── RegistrationController.java
│   │   ├── dto/
│   │   │   ├── Registration.java
│   │   │   ├── Debtor.java
│   │   │   ├── SecuredParty.java
│   │   │   └── Address.java
│   │   └── service/
│   │       └── RegistrationPublisherService.java
│   ├── src/main/resources/
│   │   └── application.yml
│   └── pom.xml
│
├── consumer-service/               # Message Consumer Service
│   ├── src/main/java/com/orosales/registration/consumer/
│   │   ├── ConsumerServiceApplication.java
│   │   ├── config/
│   │   │   ├── RabbitMQConfig.java
│   │   │   └── DataSourceConfig.java
│   │   ├── dao/
│   │   │   ├── RegistrationDao.java
│   │   │   └── RegistrationDaoImpl.java
│   │   ├── listener/
│   │   │   └── RegistrationMessageListener.java
│   │   ├── model/
│   │   │   └── [Domain models]
│   │   └── service/
│   │       └── RegistrationProcessingService.java
│   ├── src/main/resources/
│   │   └── application.yml
│   └── pom.xml
│
├── database/                       # Oracle DB Scripts
│   ├── 01_create_tables.sql
│   ├── 02_create_procedures.sql
│   └── 03_indexes.sql
│
├── docker-compose.yml
├── sample-data.json
└── README.md
```

## API Documentation

### Producer Service

#### POST /api/registrations

Submit one or more registration records for processing.

**Request:**
```json
[
  {
    "province": "ON",
    "typeOfRegistration": "PPSA",
    "reference": "REF-001",
    "termInfinite": false,
    "termInYears": 5,
    "debtors": [
      {
        "lastName": "Smith",
        "firstName": "John",
        "firstOfMiddleNames": "Robert",
        "dateOfBirth": "1985-05-15",
        "address": {
          "line1": "123 Main St",
          "line2": "Apt 4B"
        }
      }
    ],
    "securedParties": [
      {
        "enterpriseName": "ABC Bank",
        "contactLastName": "Johnson",
        "address": {
          "line1": "456 Finance Ave",
          "line2": null
        }
      }
    ],
    "collateral": "Vehicle - 2020 Honda Civic"
  }
]
```

**Response:**
```json
{
  "message": "1 registrations accepted for processing",
  "count": 1
}
```

## Message Flow

1. **Producer** receives registration array via REST API
2. **Producer** validates input and publishes each registration to `registrations.queue`
3. **RabbitMQ** routes messages to consumer
4. **Consumer** processes messages in batches (up to 100 records)
5. **Consumer** calls Oracle stored procedures to persist data
6. Failed messages are sent to `registrations.dlq` after 3 retry attempts

## Error Handling

- **Dead Letter Queue (DLQ)**: Failed messages after 3 retries
- **Retry Policy**: Exponential backoff (1s, 2s, 4s)
- **Transaction Management**: Automatic rollback on database errors
- **Validation**: Input validation at REST endpoint

## Database Schema

### Tables

- **REGISTRATIONS**: Main registration records
- **DEBTORS**: Debtor information (one-to-many with registrations)
- **SECURED_PARTIES**: Secured party information (one-to-many with registrations)

### Stored Procedures

- **INSERT_REGISTRATION**: Insert registration and return generated ID
- **INSERT_DEBTOR**: Insert debtor linked to registration
- **INSERT_SECURED_PARTY**: Insert secured party linked to registration

## Configuration

### Producer Service (application.yml)

```yaml
server:
  port: 8084

spring:
  rabbitmq:
    host: localhost
    port: 5672
    username: guest
    password: guest
```

### Consumer Service (application.yml)

```yaml
spring:
  rabbitmq:
    host: localhost
    port: 5672
    username: guest
    password: guest
  datasource:
    url: jdbc:oracle:thin:@localhost:1521/XEPDB1
    username: system
    password: oracle
    driver-class-name: oracle.jdbc.OracleDriver
    hikari:
      maximum-pool-size: 10
      minimum-idle: 5
```

## Monitoring & Troubleshooting

### Check RabbitMQ

```bash
# View messages in queue
docker exec rabbitmq rabbitmqctl list_queues name messages consumers

# View exchanges
docker exec rabbitmq rabbitmqctl list_exchanges
```

### Check Oracle DB

```bash
# Connect to Oracle
docker exec -it oracle-db sqlplus system/oracle@XEPDB1

# Useful queries
SQL> SELECT COUNT(*) FROM REGISTRATIONS;
SQL> SELECT COUNT(*) FROM DEBTORS;
SQL> SELECT COUNT(*) FROM SECURED_PARTIES;

# View recent registrations
SQL> SELECT * FROM REGISTRATIONS ORDER BY CREATED_DATE DESC FETCH FIRST 10 ROWS ONLY;
```

### View Service Logs

```bash
# Producer logs
tail -f producer-service/logs/application.log

# Consumer logs
tail -f consumer-service/logs/application.log

# Docker logs
docker-compose logs -f
```

## Performance Tuning

- **Batch Size**: Consumer processes up to 100 messages per batch
- **Connection Pool**: HikariCP with 10 max connections
- **Prefetch Count**: RabbitMQ prefetch set to 100
- **Database Indexes**: Indexed on reference, province, and foreign keys

## Cleanup

```bash
# Stop all services
docker-compose down

# Remove volumes (deletes all data)
docker-compose down -v

# Remove built artifacts
cd producer-service && mvn clean && cd ..
cd consumer-service && mvn clean && cd ..
```

## Development Tips

### Rebuild After Code Changes

```bash
# Producer service
cd producer-service && mvn clean package && cd ..

# Consumer service
cd consumer-service && mvn clean package && cd ..
```

### Reset Database

```bash
# Drop and recreate tables
docker exec -i oracle-db sqlplus system/oracle@XEPDB1 <<EOF
DROP TABLE DEBTORS CASCADE CONSTRAINTS;
DROP TABLE SECURED_PARTIES CASCADE CONSTRAINTS;
DROP TABLE REGISTRATIONS CASCADE CONSTRAINTS;
DROP PROCEDURE INSERT_REGISTRATION;
DROP PROCEDURE INSERT_DEBTOR;
DROP PROCEDURE INSERT_SECURED_PARTY;
EXIT;
EOF

# Reinitialize
docker exec -i oracle-db sqlplus system/oracle@XEPDB1 < database/01_create_tables.sql
docker exec -i oracle-db sqlplus system/oracle@XEPDB1 < database/02_create_procedures.sql
docker exec -i oracle-db sqlplus system/oracle@XEPDB1 < database/03_indexes.sql
```

## License

This is a proof-of-concept project for demonstration purposes.

## Support

For issues or questions, please refer to the individual service README files in `producer-service/` and `consumer-service/` directories.
