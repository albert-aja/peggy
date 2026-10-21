package com.peggy.business.contact.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.business.contact.dto.InteractionEventType;
import com.peggy.business.contact.entity.RecentInteraction;
import com.peggy.business.contact.mapper.RecentInteractionMapper;
import com.peggy.business.contact.service.RecentInteractionService;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.Duration;
import java.time.LocalDateTime;
import java.util.Collections;
import java.util.List;

@Slf4j
@Service
public class RecentInteractionServiceImpl
		extends ServiceImpl<RecentInteractionMapper, RecentInteraction>
		implements RecentInteractionService {

	private static final double CONTACT_BONUS = 5.0;
	private static final double DECAY_RATE = 0.05;

	@Override
	@Transactional
	public void recordInteraction(Long actorUserId, Long counterpartUserId, InteractionEventType eventType) {
		if (eventType == null) {
			return;
		}
		recordInteraction(actorUserId, counterpartUserId, eventType.getDefaultWeight(), eventType.isBidirectional());
	}

	@Override
	@Transactional
	public void recordInteraction(Long actorUserId, Long counterpartUserId, double weight, boolean bidirectional) {
		if (actorUserId == null || counterpartUserId == null || actorUserId.equals(counterpartUserId)) {
			return;
		}
		LocalDateTime now = LocalDateTime.now();
		try {
			baseMapper.upsertInteraction(actorUserId, counterpartUserId, weight, now);
			if (bidirectional) {
				baseMapper.upsertInteraction(counterpartUserId, actorUserId, weight, now);
			}
		} catch (Exception e) {
			log.error("Failed to record interaction between user {} and {}: {}", actorUserId, counterpartUserId, e.getMessage(), e);
		}
	}

	@Override
	public List<RecentInteraction> getRecentInteractions(Long userId, int limit) {
		if (userId == null) {
			return Collections.emptyList();
		}
		int safeLimit = Math.max(1, Math.min(limit, 100));
		return baseMapper.listByUserOrderByLastInteracted(userId, safeLimit);
	}

	@Override
	public double calculateScore(BigDecimal rawScore, LocalDateTime lastInteractedAt, boolean isContact) {
		double base = (rawScore != null) ? rawScore.doubleValue() : 0.0;
		double decayedScore = base;
		if (lastInteractedAt != null) {
			long daysSince = Math.max(0, Duration.between(lastInteractedAt, LocalDateTime.now()).toDays());
			decayedScore = base * (1.0 / (1.0 + DECAY_RATE * daysSince));
		}
		double bonus = isContact ? CONTACT_BONUS : 0.0;
		return decayedScore + bonus;
	}
}
