package com.peggy.business.realtime.service;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.peggy.business.realtime.dto.RealtimeMessage;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.web.socket.TextMessage;
import org.springframework.web.socket.WebSocketSession;

import java.io.IOException;
import java.util.*;
import java.util.concurrent.ConcurrentHashMap;

@Slf4j
@Service
@RequiredArgsConstructor
public class RealtimeSessionRegistry {

    private final ObjectMapper objectMapper;

    // userId -> Set<WebSocketSession>
    private final Map<Long, Set<WebSocketSession>> userSessions = new ConcurrentHashMap<>();

    // sessionId -> userId
    private final Map<String, Long> sessionToUser = new ConcurrentHashMap<>();

    // pocketId -> Set<WebSocketSession>
    private final Map<Long, Set<WebSocketSession>> pocketSessions = new ConcurrentHashMap<>();

    // sessionId -> Set<pocketId>
    private final Map<String, Set<Long>> sessionPockets = new ConcurrentHashMap<>();

    // sessionId -> WebSocketSession
    private final Map<String, WebSocketSession> sessionsById = new ConcurrentHashMap<>();

    public void registerSession(WebSocketSession session, Long userId) {
        if (session == null) return;
        sessionsById.put(session.getId(), session);
        sessionToUser.put(session.getId(), userId);
        if (userId != null) {
            userSessions.computeIfAbsent(userId, k -> ConcurrentHashMap.newKeySet()).add(session);
        }
        log.info("WebSocket session registered: {} (userId: {})", session.getId(), userId);
    }

    public void unregisterSession(WebSocketSession session) {
        if (session == null) return;
        String sessionId = session.getId();
        sessionsById.remove(sessionId);
        Long userId = sessionToUser.remove(sessionId);
        if (userId != null) {
            Set<WebSocketSession> sessions = userSessions.get(userId);
            if (sessions != null) {
                sessions.remove(session);
                if (sessions.isEmpty()) {
                    userSessions.remove(userId);
                }
            }
        }

        // Unsubscribe from all pocket rooms
        Set<Long> pockets = sessionPockets.remove(sessionId);
        if (pockets != null) {
            for (Long pocketId : pockets) {
                Set<WebSocketSession> set = pocketSessions.get(pocketId);
                if (set != null) {
                    set.remove(session);
                    if (set.isEmpty()) {
                        pocketSessions.remove(pocketId);
                    }
                }
            }
        }
        log.info("WebSocket session unregistered: {}", sessionId);
    }

    public WebSocketSession getSession(String sessionId) {
        return sessionsById.get(sessionId);
    }

    public Map<String, WebSocketSession> getAllSessions() {
        return Collections.unmodifiableMap(sessionsById);
    }

    public int broadcastToAll(RealtimeMessage message) {
        if (message == null) return 0;
        int count = 0;
        for (WebSocketSession session : sessionsById.values()) {
            if (sendMessage(session, message)) {
                count++;
            }
        }
        return count;
    }

    public boolean disconnectSession(String sessionId, String reason) {
        WebSocketSession session = sessionsById.get(sessionId);
        if (session != null) {
            try {
                if (session.isOpen()) {
                    session.close(new org.springframework.web.socket.CloseStatus(1000, reason != null ? reason : "Disconnected by administrator"));
                }
            } catch (IOException e) {
                log.warn("Error closing session {}: {}", sessionId, e.getMessage());
            } finally {
                unregisterSession(session);
            }
            return true;
        }
        return false;
    }

    public void subscribePocket(WebSocketSession session, Long pocketId) {
        if (session == null || pocketId == null) return;
        pocketSessions.computeIfAbsent(pocketId, k -> ConcurrentHashMap.newKeySet()).add(session);
        sessionPockets.computeIfAbsent(session.getId(), k -> ConcurrentHashMap.newKeySet()).add(pocketId);
    }

    public void unsubscribePocket(WebSocketSession session, Long pocketId) {
        if (session == null || pocketId == null) return;
        Set<WebSocketSession> set = pocketSessions.get(pocketId);
        if (set != null) {
            set.remove(session);
            if (set.isEmpty()) {
                pocketSessions.remove(pocketId);
            }
        }
        Set<Long> pockets = sessionPockets.get(session.getId());
        if (pockets != null) {
            pockets.remove(pocketId);
        }
    }

    public Set<Long> getPocketsForSession(WebSocketSession session) {
        if (session == null) return Collections.emptySet();
        Set<Long> set = sessionPockets.get(session.getId());
        return set != null ? new HashSet<>(set) : Collections.emptySet();
    }

    public Long getUserId(WebSocketSession session) {
        if (session == null) return null;
        return sessionToUser.get(session.getId());
    }

    public boolean sendToUser(Long userId, RealtimeMessage message) {
        if (userId == null || message == null) return false;
        Set<WebSocketSession> sessions = userSessions.get(userId);
        if (sessions == null || sessions.isEmpty()) {
            return false;
        }

        boolean sentAny = false;
        for (WebSocketSession session : sessions) {
            if (sendMessage(session, message)) {
                sentAny = true;
            }
        }
        return sentAny;
    }

    public void broadcastToPocket(Long pocketId, RealtimeMessage message, WebSocketSession excludeSession) {
        if (pocketId == null || message == null) return;
        Set<WebSocketSession> sessions = pocketSessions.get(pocketId);
        if (sessions == null || sessions.isEmpty()) return;

        for (WebSocketSession session : sessions) {
            if (excludeSession != null && session.getId().equals(excludeSession.getId())) {
                continue;
            }
            sendMessage(session, message);
        }
    }

    public boolean sendMessage(WebSocketSession session, RealtimeMessage message) {
        if (session == null || !session.isOpen()) return false;
        try {
            if (message.getTimestamp() == null) {
                message.setTimestamp(System.currentTimeMillis());
            }
            String payload = objectMapper.writeValueAsString(message);
            synchronized (session) {
                if (session.isOpen()) {
                    session.sendMessage(new TextMessage(payload));
                    return true;
                }
            }
        } catch (IOException e) {
            log.warn("Failed to send WebSocket message to session {}: {}", session.getId(), e.getMessage());
        }
        return false;
    }

    public int getActiveSessionsCount() {
        return sessionToUser.size();
    }

    public int getConnectedUsersCount() {
        return userSessions.size();
    }
}
