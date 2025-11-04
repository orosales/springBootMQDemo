package com.orosales.registration.producer.config;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.SerializationFeature;
import com.fasterxml.jackson.datatype.jsr310.JavaTimeModule;
import org.springframework.amqp.core.*;
import org.springframework.amqp.rabbit.connection.ConnectionFactory;
import org.springframework.amqp.rabbit.core.RabbitTemplate;
import org.springframework.amqp.support.converter.Jackson2JsonMessageConverter;
import org.springframework.amqp.support.converter.MessageConverter;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

/**
 * RabbitMQ Configuration for Producer Service
 * Configures exchanges, queues, bindings, and message converters
 */
@Configuration
public class RabbitMQConfig {

    @Value("${rabbitmq.queue.name:registrations.queue}")
    private String queueName;

    @Value("${rabbitmq.exchange.name:registrations.exchange}")
    private String exchangeName;

    @Value("${rabbitmq.routing.key:registrations.routing.key}")
    private String routingKey;

    @Value("${rabbitmq.dlq.name:registrations.dlq}")
    private String deadLetterQueueName;

    @Value("${rabbitmq.dlq.exchange.name:registrations.dlq.exchange}")
    private String deadLetterExchangeName;

    @Value("${rabbitmq.dlq.routing.key:registrations.dlq.routing.key}")
    private String deadLetterRoutingKey;

    /**
     * Main queue for registration messages
     * Configured with Dead Letter Exchange for failed messages
     */
    @Bean
    public Queue registrationQueue() {
        return QueueBuilder.durable(queueName)
                .withArgument("x-dead-letter-exchange", deadLetterExchangeName)
                .withArgument("x-dead-letter-routing-key", deadLetterRoutingKey)
                .build();
    }

    /**
     * Dead Letter Queue for failed messages
     */
    @Bean
    public Queue deadLetterQueue() {
        return QueueBuilder.durable(deadLetterQueueName).build();
    }

    /**
     * Main exchange for routing registration messages
     */
    @Bean
    public DirectExchange registrationExchange() {
        return new DirectExchange(exchangeName);
    }

    /**
     * Dead Letter Exchange for failed messages
     */
    @Bean
    public DirectExchange deadLetterExchange() {
        return new DirectExchange(deadLetterExchangeName);
    }

    /**
     * Binding between main queue and exchange
     */
    @Bean
    public Binding registrationBinding(Queue registrationQueue, DirectExchange registrationExchange) {
        return BindingBuilder
                .bind(registrationQueue)
                .to(registrationExchange)
                .with(routingKey);
    }

    /**
     * Binding between dead letter queue and exchange
     */
    @Bean
    public Binding deadLetterBinding(Queue deadLetterQueue, DirectExchange deadLetterExchange) {
        return BindingBuilder
                .bind(deadLetterQueue)
                .to(deadLetterExchange)
                .with(deadLetterRoutingKey);
    }

    /**
     * JSON message converter with support for Java 8 date/time types
     */
    @Bean
    public MessageConverter messageConverter() {
        ObjectMapper objectMapper = new ObjectMapper();
        objectMapper.registerModule(new JavaTimeModule());
        objectMapper.disable(SerializationFeature.WRITE_DATES_AS_TIMESTAMPS);
        return new Jackson2JsonMessageConverter(objectMapper);
    }

    /**
     * RabbitMQ Template for sending messages
     */
    @Bean
    public RabbitTemplate rabbitTemplate(ConnectionFactory connectionFactory) {
        RabbitTemplate rabbitTemplate = new RabbitTemplate(connectionFactory);
        rabbitTemplate.setMessageConverter(messageConverter());
        return rabbitTemplate;
    }
}
