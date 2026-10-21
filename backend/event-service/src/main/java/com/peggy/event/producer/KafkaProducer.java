package com.peggy.event.producer;

import com.peggy.shared.events.UserCreatedEvent;
import org.springframework.kafka.core.KafkaTemplate;
import org.springframework.stereotype.Component;

/**
 * Placeholder Kafka producer for events originated within event-service (e.g. re-publishing).
 */
@Component
public class KafkaProducer {

	private final KafkaTemplate<String, Object> kafkaTemplate;

	public KafkaProducer(KafkaTemplate<String, Object> kafkaTemplate) {
		this.kafkaTemplate = kafkaTemplate;
	}

	public void publishUserCreated(UserCreatedEvent event) {
		kafkaTemplate.send("user-created", event);
	}
}
