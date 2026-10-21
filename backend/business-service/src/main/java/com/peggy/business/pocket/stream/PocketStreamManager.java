package com.peggy.business.pocket.stream;

import com.peggy.business.pocket.dto.ActivityCommentDTO;
import com.peggy.business.pocket.dto.ActivityReactionDTO;
import com.peggy.business.pocket.dto.PocketActivityDTO;
import lombok.extern.slf4j.Slf4j;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import org.springframework.web.servlet.mvc.method.annotation.SseEmitter;

import java.io.IOException;
import java.util.*;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.CopyOnWriteArrayList;

/**
 * Manages Server-Sent Events (SSE) connections for real-time pocket activity,
 * chat messages, comment replies, and emoji reaction synchronization.
 */
@Slf4j
@Component
public class PocketStreamManager {

	private static final Long DEFAULT_TIMEOUT = 30 * 60 * 1000L; // 30 mins
	private final Map<Long, CopyOnWriteArrayList<SseEmitter>> pocketEmitters = new ConcurrentHashMap<>();

	public SseEmitter subscribe(Long pocketId, Long userId) {
		SseEmitter emitter = new SseEmitter(DEFAULT_TIMEOUT);

		pocketEmitters.computeIfAbsent(pocketId, k -> new CopyOnWriteArrayList<>()).add(emitter);

		Runnable cleanup = () -> removeEmitter(pocketId, emitter);
		emitter.onCompletion(cleanup);
		emitter.onTimeout(cleanup);
		emitter.onError(e -> cleanup.run());

		try {
			// Send initial connected acknowledgement event
			Map<String, Object> welcome = new HashMap<>();
			welcome.put("status", "CONNECTED");
			welcome.put("pocketId", pocketId);
			welcome.put("userId", userId);
			welcome.put("timestamp", System.currentTimeMillis());

			emitter.send(SseEmitter.event()
					.name("connected")
					.data(welcome));
		} catch (IOException e) {
			cleanup.run();
		}

		return emitter;
	}

	public void broadcastActivity(Long pocketId, PocketActivityDTO dto) {
		broadcastToPocket(pocketId, "activity", dto);
	}

	public void broadcastComment(Long pocketId, Long activityId, ActivityCommentDTO dto) {
		Map<String, Object> payload = new HashMap<>();
		payload.put("activityId", activityId);
		payload.put("comment", dto);
		broadcastToPocket(pocketId, "comment", payload);
	}

	public void broadcastReaction(Long pocketId, Long activityId, ActivityReactionDTO dto) {
		Map<String, Object> payload = new HashMap<>();
		payload.put("activityId", activityId);
		payload.put("reaction", dto);
		broadcastToPocket(pocketId, "reaction", payload);
	}

	private void broadcastToPocket(Long pocketId, String eventName, Object data) {
		CopyOnWriteArrayList<SseEmitter> emitters = pocketEmitters.get(pocketId);
		if (emitters == null || emitters.isEmpty()) {
			return;
		}

		List<SseEmitter> deadEmitters = new ArrayList<>();
		for (SseEmitter emitter : emitters) {
			try {
				emitter.send(SseEmitter.event()
						.name(eventName)
						.data(data));
			} catch (Exception e) {
				deadEmitters.add(emitter);
			}
		}

		if (!deadEmitters.isEmpty()) {
			emitters.removeAll(deadEmitters);
		}
	}

	private void removeEmitter(Long pocketId, SseEmitter emitter) {
		CopyOnWriteArrayList<SseEmitter> emitters = pocketEmitters.get(pocketId);
		if (emitters != null) {
			emitters.remove(emitter);
			if (emitters.isEmpty()) {
				pocketEmitters.remove(pocketId);
			}
		}
	}

	public int getActiveSubscriptionCount(Long pocketId) {
		CopyOnWriteArrayList<SseEmitter> list = pocketEmitters.get(pocketId);
		return list != null ? list.size() : 0;
	}

	@Scheduled(fixedRate = 25000)
	public void sendHeartbeat() {
		for (Map.Entry<Long, CopyOnWriteArrayList<SseEmitter>> entry : pocketEmitters.entrySet()) {
			List<SseEmitter> dead = new ArrayList<>();
			for (SseEmitter emitter : entry.getValue()) {
				try {
					emitter.send(SseEmitter.event().comment("ping"));
				} catch (Exception e) {
					dead.add(emitter);
				}
			}
			if (!dead.isEmpty()) {
				entry.getValue().removeAll(dead);
			}
		}
	}
}
