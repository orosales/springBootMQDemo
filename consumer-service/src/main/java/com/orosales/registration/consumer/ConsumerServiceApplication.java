package com.orosales.registration.consumer;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.context.ConfigurableApplicationContext;
import org.springframework.core.env.Environment;

import java.net.InetAddress;
import java.net.UnknownHostException;

/**
 * Main Application Class for Registration Consumer Service
 * Processes registration messages from RabbitMQ and persists to Oracle Database
 */
@SpringBootApplication
public class ConsumerServiceApplication {

    private static final Logger logger = LoggerFactory.getLogger(ConsumerServiceApplication.class);

    public static void main(String[] args) {
        ConfigurableApplicationContext context = SpringApplication.run(ConsumerServiceApplication.class, args);
        logApplicationStartup(context.getEnvironment());
    }

    /**
     * Log application startup information
     */
    private static void logApplicationStartup(Environment env) {
        String hostAddress = "localhost";
        try {
            hostAddress = InetAddress.getLocalHost().getHostAddress();
        } catch (UnknownHostException e) {
            logger.warn("The host name could not be determined, using 'localhost' as fallback");
        }

        logger.info("""

                ----------------------------------------------------------
                Application '{}' is running!
                Profile(s):   {}
                RabbitMQ:     {}:{}
                Database:     {}
                Queue:        {}
                Batch Size:   {}
                Host:         {}
                ----------------------------------------------------------
                Consumer service is now listening for registration messages...
                ----------------------------------------------------------
                """,
                env.getProperty("spring.application.name"),
                env.getActiveProfiles().length == 0 ? env.getDefaultProfiles() : env.getActiveProfiles(),
                env.getProperty("spring.rabbitmq.host"),
                env.getProperty("spring.rabbitmq.port"),
                env.getProperty("spring.datasource.url"),
                env.getProperty("rabbitmq.queue.name"),
                env.getProperty("rabbitmq.listener.batch-size"),
                hostAddress
        );
    }
}
