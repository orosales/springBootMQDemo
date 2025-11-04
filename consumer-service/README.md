# Registration Consumer Service

Message consumer service that processes registration data from RabbitMQ and persists to Oracle Database.

## Overview

The Consumer Service is a Spring Boot application that:
- Listens for messages from RabbitMQ
- Processes registrations in batches (up to 100 records)
- Persists data to Oracle Database using stored procedures
- Implements transaction management
- Handles failures with retry logic and Dead Letter Queue

## Technology Stack

- Spring Boot 3.2.5 (LTS)
- Spring AMQP (RabbitMQ)
- Spring JDBC (Database access)
- Oracle JDBC Driver
- HikariCP (Connection pooling)
- Java 21
- Lombok

## Project Structure

```
consumer-service/
├── src/main/java/com/orosales/registration/consumer/
│   ├── ConsumerServiceApplication.java        # Main application class
│   ├── config/
│   │   ├── DataSourceConfig.java              # HikariCP configuration
│   │   └── RabbitMQConfig.java                # RabbitMQ & DLQ config
│   ├── dao/
│   │   ├── RegistrationDao.java               # DAO interface
│   │   └── RegistrationDaoImpl.java           # SimpleJdbcCall impl
│   ├── listener/
│   │   └── RegistrationMessageListener.java   # Message consumer
│   ├── model/
│   │   ├── Address.java
│   │   ├── Debtor.java
│   │   ├── Registration.java
│   │   └── SecuredParty.java
│   └── service/
│       └── RegistrationProcessingService.java # Business logic
└── src/main/resources/
    └── application.yml                         # Configuration
```

## Message Processing Flow

```
1. RabbitMQ Queue → Listener receives batch (max 100 messages)
2. For each registration:
   a. Insert REGISTRATION record → Get ID
   b. Insert DEBTOR records (linked to registration)
   c. Insert SECURED_PARTY records (linked to registration)
3. Commit transaction
4. Acknowledge messages
5. If error → Retry (3 attempts) → Send to DLQ
```

## Database Operations

### Stored Procedures Used

1. **INSERT_REGISTRATION**
   - Inserts main registration record
   - Returns generated registration ID

2. **INSERT_DEBTOR**
   - Inserts debtor linked to registration
   - Returns generated debtor ID

3. **INSERT_SECURED_PARTY**
   - Inserts secured party linked to registration
   - Returns generated secured party ID

### DAO Implementation

Uses Spring's `SimpleJdbcCall` for optimal stored procedure invocation:

```java
SimpleJdbcCall insertRegistrationCall = new SimpleJdbcCall(jdbcTemplate)
    .withProcedureName("INSERT_REGISTRATION")
    .declareParameters(
        new SqlParameter("p_province", Types.VARCHAR),
        new SqlParameter("p_reference", Types.VARCHAR),
        // ... other parameters
        new SqlOutParameter("p_registration_id", Types.NUMERIC)
    );
```

## Configuration

### application.yml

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
    hikari:
      maximum-pool-size: 10
      minimum-idle: 5

rabbitmq:
  listener:
    batch-size: 100
    prefetch-count: 100
```

### Environment Variables

Override configuration:

```bash
SPRING_RABBITMQ_HOST=rabbitmq-server
SPRING_DATASOURCE_URL=jdbc:oracle:thin:@oracle-db:1521/XEPDB1
SPRING_DATASOURCE_USERNAME=system
SPRING_DATASOURCE_PASSWORD=oracle
```

## Building and Running

### Build with Maven

```bash
cd consumer-service
mvn clean package
```

### Run with Maven

```bash
mvn spring-boot:run
```

### Run JAR

```bash
java -jar target/consumer-service-1.0.0.jar
```

### Run with Docker

```bash
# Build image
docker build -t consumer-service:1.0.0 .

# Run container
docker run \
  -e SPRING_RABBITMQ_HOST=rabbitmq \
  -e SPRING_DATASOURCE_URL=jdbc:oracle:thin:@oracle-db:1521/XEPDB1 \
  consumer-service:1.0.0
```

## Error Handling and Retry

### Retry Policy

- **Max Attempts:** 3
- **Initial Interval:** 1 second
- **Multiplier:** 2.0 (exponential backoff)
- **Max Interval:** 10 seconds
- **Backoff:** 1s → 2s → 4s

### Dead Letter Queue (DLQ)

Failed messages after 3 retries are sent to:
- **Queue:** `registrations.dlq`
- **Exchange:** `registrations.dlq.exchange`

### Viewing Failed Messages

```bash
# Connect to RabbitMQ management
open http://localhost:15672

# Navigate to Queues → registrations.dlq
# View messages and manually reprocess or investigate
```

## Transaction Management

All database operations are wrapped in transactions using `@Transactional`:

```java
@Transactional
public void processSingleRegistration(Registration registration) {
    Long registrationId = registrationDao.insertRegistration(registration);
    // Insert debtors and secured parties
    // If any operation fails, entire transaction is rolled back
}
```

## Batch Processing

### Configuration

```yaml
rabbitmq:
  listener:
    batch-size: 100        # Process up to 100 messages per batch
    prefetch-count: 100    # Prefetch 100 messages from queue
```

### Benefits

- **Higher Throughput:** Process multiple records efficiently
- **Reduced Network Overhead:** Fewer round trips to RabbitMQ
- **Better Resource Utilization:** Batch database operations

### Monitoring Batch Performance

```bash
# View consumer logs
tail -f logs/consumer-service.log | grep "batch"

# Example output:
# Received batch of 50 registration message(s) from queue
# Successfully processed batch of 50 registration(s) in 1250 ms
# Average processing time per registration: 25.00 ms
```

## Database Connection Pooling

### HikariCP Configuration

```yaml
spring:
  datasource:
    hikari:
      pool-name: RegistrationConsumerPool
      maximum-pool-size: 10
      minimum-idle: 5
      connection-timeout: 30000
      idle-timeout: 600000
      max-lifetime: 1800000
```

### Monitoring Connection Pool

```bash
# View HikariCP logs
tail -f logs/consumer-service.log | grep Hikari
```

## Logging

Logs are written to:
- Console: INFO level
- File: `logs/consumer-service.log` (DEBUG level)

### Important Log Patterns

```bash
# Message received
grep "Received batch" logs/consumer-service.log

# Successfully processed
grep "Successfully processed" logs/consumer-service.log

# Errors
grep "ERROR" logs/consumer-service.log

# Database operations
grep "Calling INSERT_" logs/consumer-service.log
```

## Monitoring

### Actuator Endpoints

**Note:** The consumer service is a pure message-driven daemon without `spring-boot-starter-web`, so actuator endpoints are **not exposed over HTTP** by default. Monitoring is done through:

- **Application Logs:** `logs/consumer-service.log`
- **RabbitMQ Management UI:** Monitor queue depth and consumer status
- **Database Queries:** Check record counts in Oracle

If you need HTTP health endpoints (e.g., for Kubernetes liveness probes), add `spring-boot-starter-web` to `pom.xml`:

```xml
<dependency>
    <groupId>org.springframework.boot</groupId>
    <artifactId>spring-boot-starter-web</artifactId>
</dependency>
```

Then actuator endpoints would be available at:
- Health: `http://localhost:8080/actuator/health`
- Metrics: `http://localhost:8080/actuator/metrics`

### Key Metrics to Monitor

1. **Message Processing Rate**
   ```bash
   # Count processed registrations
   grep "Successfully processed registration" logs/consumer-service.log | wc -l
   ```

2. **Error Rate**
   ```bash
   # Count failed registrations
   grep "Failed to process registration" logs/consumer-service.log | wc -l
   ```

3. **Database Query Performance**
   - Check stored procedure execution times in logs
   - Monitor HikariCP pool utilization

## Troubleshooting

### Cannot connect to RabbitMQ

**Error:** `java.net.ConnectException: Connection refused`

**Solution:**
1. Verify RabbitMQ is running: `docker ps | grep rabbitmq`
2. Check configuration: `spring.rabbitmq.host` and `spring.rabbitmq.port`
3. Test connection: `telnet localhost 5672`

### Cannot connect to Oracle Database

**Error:** `java.sql.SQLException: IO Error: The Network Adapter could not establish the connection`

**Solution:**
1. Verify Oracle is running: `docker ps | grep oracle`
2. Check JDBC URL: `jdbc:oracle:thin:@localhost:1521/XEPDB1`
3. Verify credentials: username/password
4. Test connection: `sqlplus system/oracle@localhost:1521/XEPDB1`

### Stored Procedure Not Found

**Error:** `ORA-06550: PLS-00201: identifier 'INSERT_REGISTRATION' must be declared`

**Solution:**
1. Ensure database scripts have been executed
2. Run: `docker exec -i oracle-db sqlplus system/oracle@XEPDB1 < database/02_create_procedures.sql`
3. Verify: `SELECT object_name FROM user_objects WHERE object_type = 'PROCEDURE'`

### Messages Going to DLQ

**Issue:** All messages ending up in DLQ

**Investigation:**
1. Check consumer logs for errors
2. Verify stored procedures are working
3. Test database connectivity
4. Review validation logic

**Reprocessing DLQ Messages:**
```bash
# Move messages from DLQ back to main queue
# Option 1: Use RabbitMQ Shovel plugin
# Option 2: Use RabbitMQ Management UI
# Option 3: Write custom reprocessing script
```

### Connection Pool Exhausted

**Error:** `HikariPool - Connection is not available`

**Solution:**
1. Increase pool size: `spring.datasource.hikari.maximum-pool-size: 20`
2. Check for connection leaks
3. Reduce batch size if needed
4. Monitor long-running transactions

## Performance Tuning

### Optimization Tips

1. **Batch Size**
   - Larger batches = better throughput
   - But: Longer processing time per batch
   - Recommended: 50-100 for balanced performance

2. **Connection Pool**
   - Max pool size ≥ concurrent message consumers
   - Monitor pool utilization
   - Adjust based on workload

3. **Prefetch Count**
   - Match batch size for optimal performance
   - Too high = memory pressure
   - Too low = underutilized consumers

4. **Database Indexes**
   - Ensure indexes are created (see database/03_indexes.sql)
   - Monitor query performance
   - Gather statistics regularly

### Performance Metrics

```bash
# Average processing time
grep "Average processing time" logs/consumer-service.log

# Batch processing throughput
grep "Successfully processed batch" logs/consumer-service.log
```

## Dependencies

Key Maven dependencies:

```xml
<dependency>
    <groupId>org.springframework.boot</groupId>
    <artifactId>spring-boot-starter-amqp</artifactId>
</dependency>
<dependency>
    <groupId>org.springframework.boot</groupId>
    <artifactId>spring-boot-starter-jdbc</artifactId>
</dependency>
<dependency>
    <groupId>com.oracle.database.jdbc</groupId>
    <artifactId>ojdbc11</artifactId>
</dependency>
<dependency>
    <groupId>com.zaxxer</groupId>
    <artifactId>HikariCP</artifactId>
</dependency>
```

## Best Practices

1. **Always use transactions** for database operations
2. **Monitor DLQ** regularly for failed messages
3. **Log important events** for debugging and auditing
4. **Use batch processing** for high throughput
5. **Configure connection pooling** appropriately
6. **Implement health checks** for dependencies
7. **Handle errors gracefully** with retry logic
8. **Test stored procedures** independently before integration

## License

This is a proof-of-concept project for demonstration purposes.
