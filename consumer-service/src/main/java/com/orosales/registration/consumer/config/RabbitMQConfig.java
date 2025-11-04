package com.orosales.registration.consumer.config;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.SerializationFeature;
import com.fasterxml.jackson.datatype.jsr310.JavaTimeModule;
import org.springframework.amqp.core.*;
import org.springframework.amqp.rabbit.config.RetryInterceptorBuilder;
import org.springframework.amqp.rabbit.config.SimpleRabbitListenerContainerFactory;
import org.springframework.amqp.rabbit.connection.ConnectionFactory;
import org.springframework.amqp.rabbit.retry.RejectAndDontRequeueRecoverer;
import org.springframework.amqp.support.converter.Jackson2JsonMessageConverter;
import org.springframework.amqp.support.converter.MessageConverter;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.retry.interceptor.RetryOperationsInterceptor;

/**
 * RabbitMQ Configuration for Consumer Service
 * Configures message listeners with batch processing, DLQ, and retry policies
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

    @Value("${rabbitmq.listener.batch-size:100}")
    private int batchSize;

    @Value("${rabbitmq.listener.prefetch-count:100}")
    private int prefetchCount;

    /**
     * Main queue for registration messages with DLX configuration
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
     * Main exchange
     */
    @Bean
    public DirectExchange registrationExchange() {
        return new DirectExchange(exchangeName);
    }

    /**
     * Dead Letter Exchange
     */
    @Bean
    public DirectExchange deadLetterExchange() {
        return new DirectExchange(deadLetterExchangeName);
    }

    /**
     * Binding for main queue
     */
    @Bean
    public Binding registrationBinding(Queue registrationQueue, DirectExchange registrationExchange) {
        return BindingBuilder
                .bind(registrationQueue)
                .to(registrationExchange)
                .with(routingKey);
    }

    /**
     * Binding for dead letter queue
     */
    @Bean
    public Binding deadLetterBinding(Queue deadLetterQueue, DirectExchange deadLetterExchange) {
        return BindingBuilder
                .bind(deadLetterQueue)
                .to(deadLetterExchange)
                .with(deadLetterRoutingKey);
    }

    /**
     * JSON message converter with Java 8 date/time support
     */
    @Bean
    public MessageConverter messageConverter() {
        ObjectMapper objectMapper = new ObjectMapper();
        objectMapper.registerModule(new JavaTimeModule());
        objectMapper.disable(SerializationFeature.WRITE_DATES_AS_TIMESTAMPS);
        return new Jackson2JsonMessageConverter(objectMapper);
    }

    /**
     * Retry interceptor with exponential backoff
     * Retries 3 times: 1s, 2s, 4s
     * After 3 failures, message is sent to DLQ
     */
    @Bean
    public RetryOperationsInterceptor retryInterceptor() {
        return RetryInterceptorBuilder.stateless()
                .maxAttempts(3)
                .backOffOptions(1000, 2.0, 10000) // initial, multiplier, max
                .recoverer(new RejectAndDontRequeueRecoverer())
                .build();
    }

    /**
     * Rabbit Listener Container Factory with batch processing support
     */
    @Bean
    public SimpleRabbitListenerContainerFactory rabbitListenerContainerFactory(
            ConnectionFactory connectionFactory) {

        SimpleRabbitListenerContainerFactory factory = new SimpleRabbitListenerContainerFactory();
        factory.setConnectionFactory(connectionFactory);
        factory.setMessageConverter(messageConverter());

        // Batch processing configuration
        factory.setBatchListener(true);
        factory.setBatchSize(batchSize);
        factory.setConsumerBatchEnabled(true);

        // Prefetch configuration
        factory.setPrefetchCount(prefetchCount);

        // Retry configuration
        factory.setAdviceChain(retryInterceptor());

        // Acknowledge mode
        factory.setAcknowledgeMode(AcknowledgeMode.AUTO);

        return factory;
    }
}
