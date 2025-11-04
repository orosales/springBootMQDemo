# Registration Producer Service

REST API service that receives registration data and publishes messages to RabbitMQ.

## Overview

The Producer Service is a Spring Boot REST API that:
- Accepts registration data via POST endpoint
- Validates input using Jakarta Bean Validation
- Publishes messages to RabbitMQ for asynchronous processing
- Provides health check endpoints

## Technology Stack

- Spring Boot 3.2.5 (LTS)
- Spring Web (REST API)
- Spring AMQP (RabbitMQ)
- Java 21
- Lombok
- Jackson (JSON)

## Project Structure

```
producer-service/
├── src/main/java/com/orosales/registration/producer/
│   ├── ProducerServiceApplication.java       # Main application class
│   ├── config/
│   │   └── RabbitMQConfig.java               # RabbitMQ configuration
│   ├── controller/
│   │   └── RegistrationController.java       # REST endpoints
│   ├── dto/
│   │   ├── Address.java
│   │   ├── ApiResponse.java
│   │   ├── Debtor.java
│   │   ├── Registration.java
│   │   └── SecuredParty.java
│   └── service/
│       └── RegistrationPublisherService.java # Message publishing
└── src/main/resources/
    └── application.yml                        # Configuration
```

## API Endpoints

### Submit Registrations

**POST** `/api/registrations`

Submit one or more registration records for processing.

**Request Body:**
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

**Response (202 Accepted):**
```json
{
  "message": "1 registration(s) accepted for processing",
  "count": 1,
  "success": true
}
```

**Validation Rules:**
- `province`: Required, max 10 characters
- `typeOfRegistration`: Required, max 50 characters
- `reference`: Required, max 100 characters
- `termInfinite`: Required boolean
- `termInYears`: Required if `termInfinite` is false, must be 1-999
- `debtors`: At least one debtor required
- `securedParties`: At least one secured party required
- `collateral`: Required, max 4000 characters

### Health Check

**GET** `/api/registrations/health`

Check service health status.

**Response (200 OK):**
```json
{
  "status": "UP",
  "service": "Producer Service"
}
```

## Configuration

### application.yml

```yaml
server:
  port: 8084

spring:
  rabbitmq:
    host: localhost
    port: 5672
    username: guest
    password: guest

rabbitmq:
  queue:
    name: registrations.queue
  exchange:
    name: registrations.exchange
  routing:
    key: registrations.routing.key
```

### Environment Variables

Override configuration using environment variables:

```bash
SPRING_RABBITMQ_HOST=rabbitmq-server
SPRING_RABBITMQ_PORT=5672
SPRING_RABBITMQ_USERNAME=admin
SPRING_RABBITMQ_PASSWORD=secret
```

## Building and Running

### Build with Maven

```bash
cd producer-service
mvn clean package
```

### Run with Maven

```bash
mvn spring-boot:run
```

### Run JAR

```bash
java -jar target/producer-service-1.0.0.jar
```

### Run with Docker

```bash
# Build image
docker build -t producer-service:1.0.0 .

# Run container
docker run -p 8084:8084 \
  -e SPRING_RABBITMQ_HOST=rabbitmq \
  producer-service:1.0.0
```

## Testing

### Submit Test Data

```bash
# Using curl
curl -X POST http://localhost:8084/api/registrations \
  -H "Content-Type: application/json" \
  -d @../sample-data.json

# Using httpie
http POST http://localhost:8084/api/registrations < ../sample-data.json
```

### Check Health

```bash
curl http://localhost:8084/api/registrations/health
```

## Error Handling

### Validation Errors (400 Bad Request)

```json
{
  "success": false,
  "message": "Validation failed",
  "errors": {
    "province": "Province is required",
    "reference": "Reference is required"
  }
}
```

### Server Errors (500 Internal Server Error)

```json
{
  "message": "Failed to process registrations: Connection refused",
  "success": false
}
```

## Logging

Logs are written to:
- Console: INFO level
- File: `logs/producer-service.log` (DEBUG level)

### Log Levels

```yaml
logging:
  level:
    com.orosales.registration.producer: DEBUG
    org.springframework.amqp: INFO
```

## Monitoring

### Actuator Endpoints

- Health: `http://localhost:8084/actuator/health`
- Info: `http://localhost:8084/actuator/info`
- Metrics: `http://localhost:8084/actuator/metrics`

## Dependencies

Key Maven dependencies:

```xml
<dependency>
    <groupId>org.springframework.boot</groupId>
    <artifactId>spring-boot-starter-web</artifactId>
</dependency>
<dependency>
    <groupId>org.springframework.boot</groupId>
    <artifactId>spring-boot-starter-amqp</artifactId>
</dependency>
<dependency>
    <groupId>org.springframework.boot</groupId>
    <artifactId>spring-boot-starter-validation</artifactId>
</dependency>
```

## Troubleshooting

### Cannot connect to RabbitMQ

**Error:** `java.net.ConnectException: Connection refused`

**Solution:**
1. Ensure RabbitMQ is running: `docker ps | grep rabbitmq`
2. Check RabbitMQ host/port in configuration
3. Verify network connectivity

### Validation errors

**Error:** Registration data rejected

**Solution:**
1. Review validation rules above
2. Check sample-data.json for correct format
3. Ensure all required fields are present

### Port already in use

**Error:** `Port 8084 was already in use`

**Solution:**
1. Change port in application.yml: `server.port: 8085`
2. Or kill process using port 8084
3. Or run with: `mvn spring-boot:run -Dserver.port=8085`

## Performance Tips

- Batch multiple registrations in a single API call
- Use connection pooling for RabbitMQ (default in Spring AMQP)
- Enable publisher confirms for reliability (already configured)
- Monitor RabbitMQ queue depth

## License

This is a proof-of-concept project for demonstration purposes.
