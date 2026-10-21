package com.peggy.event.consumer;

import com.peggy.event.handler.EventHandler;
import com.peggy.shared.events.TransactionCreatedEvent;
import com.peggy.shared.events.UserCreatedEvent;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.kafka.annotation.KafkaListener;
import org.springframework.stereotype.Component;

/**
 * Kafka consumer for domain events published across microservices.
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class KafkaConsumer {

	private final EventHandler eventHandler;

	@KafkaListener(topics = "transaction-created", groupId = "${spring.kafka.consumer.group-id:peggy-event-group}")
	public void onTransactionCreated(TransactionCreatedEvent event) {
		log.info("Received transaction-created event for txId={}", event.getTransactionId());
		eventHandler.handleTransactionCreated(event);
	}

	@KafkaListener(topics = "user-created", groupId = "${spring.kafka.consumer.group-id:peggy-event-group}")
	public void onUserCreated(UserCreatedEvent event) {
		log.info("Received user-created event for userId={}", event.getUserId());
		eventHandler.handleUserCreated(event);
	}
}
