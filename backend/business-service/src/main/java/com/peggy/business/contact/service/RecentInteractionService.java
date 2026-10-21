package com.peggy.business.contact.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.business.contact.dto.InteractionEventType;
import com.peggy.business.contact.entity.RecentInteraction;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;

public interface RecentInteractionService extends IService<RecentInteraction> {

	/**
	 * Records an interaction event between two users.
	 * If event is bidirectional, updates both (A, B) and (B, A).
	 */
	void recordInteraction(Long actorUserId, Long counterpartUserId, InteractionEventType eventType);

	/**
	 * Custom weight record interaction.
	 */
	void recordInteraction(Long actorUserId, Long counterpartUserId, double weight, boolean bidirectional);

	/**
	 * Retrieves recent interaction candidates for a user ordered by last interacted time.
	 */
	List<RecentInteraction> getRecentInteractions(Long userId, int limit);

	/**
	 * Calculates ranking score with recency time decay and contact bonus.
	 */
	double calculateScore(BigDecimal rawScore, LocalDateTime lastInteractedAt, boolean isContact);
}
