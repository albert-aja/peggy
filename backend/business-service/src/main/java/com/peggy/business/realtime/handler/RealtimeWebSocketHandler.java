package com.peggy.business.realtime.handler;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.peggy.business.realtime.dto.CollaboratorPresenceDto;
import com.peggy.business.realtime.dto.RealtimeMessage;
import com.peggy.business.realtime.service.RealtimePresenceService;
import com.peggy.business.realtime.service.RealtimeSessionRegistry;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;
import org.springframework.web.socket.CloseStatus;
import org.springframework.web.socket.TextMessage;
import org.springframework.web.socket.WebSocketSession;
import org.springframework.web.socket.handler.TextWebSocketHandler;

import java.net.URI;
import java.util.*;

@Slf4j
@Component
@RequiredArgsConstructor
public class RealtimeWebSocketHandler extends TextWebSocketHandler {

    private final ObjectMapper objectMapper;
    private final RealtimeSessionRegistry sessionRegistry;
    private final RealtimePresenceService presenceService;
    private final com.peggy.business.realtime.service.RealtimeTelemetryService telemetryService;

    @Override
    public void afterConnectionEstablished(WebSocketSession session) {
        Long userId = extractUserId(session);
        sessionRegistry.registerSession(session, userId);
        telemetryService.recordSessionConnected(session, userId);

        // Send Welcome ACK
        RealtimeMessage ack = RealtimeMessage.builder()
                .type("ACK")
                .userId(userId)
                .content("Connected to Peggy Real-Time WebSocket Gateway")
                .timestamp(System.currentTimeMillis())
                .data(Map.of("sessionId", session.getId()))
                .build();
        sessionRegistry.sendMessage(session, ack);
        telemetryService.recordMessageOut(session, ack);
    }

    @Override
    protected void handleTextMessage(WebSocketSession session, TextMessage message) {
        try {
            String payload = message.getPayload();
            RealtimeMessage request = objectMapper.readValue(payload, RealtimeMessage.class);
            if (request == null || request.getType() == null) return;

            telemetryService.recordMessageIn(session, request);

            String type = request.getType().toUpperCase();
            Long userId = request.getUserId() != null ? request.getUserId() : sessionRegistry.getUserId(session);

            switch (type) {
                case "PING":
                    RealtimeMessage pong = RealtimeMessage.builder()
                            .type("PONG")
                            .timestamp(System.currentTimeMillis())
                            .build();
                    sessionRegistry.sendMessage(session, pong);
                    break;

                case "SUBSCRIBE_POCKET":
                case "JOIN_POCKET":
                    handleJoinPocket(session, request, userId);
                    break;

                case "UNSUBSCRIBE_POCKET":
                case "LEAVE_POCKET":
                    handleLeavePocket(session, request, userId);
                    break;

                case "TYPING":
                case "PRESENCE_TYPING":
                    handleTyping(session, request, userId);
                    break;

                case "HEARTBEAT":
                case "PRESENCE_HEARTBEAT":
                    handleHeartbeat(session, request, userId);
                    break;

                case "GET_COLLABORATORS":
                    handleGetCollaborators(session, request);
                    break;

                default:
                    log.debug("Unhandled realtime message type: {}", type);
                    break;
            }
        } catch (Exception e) {
            log.warn("Error handling realtime text message from session {}: {}", session.getId(), e.getMessage());
        }
    }

    private void handleJoinPocket(WebSocketSession session, RealtimeMessage request, Long userId) {
        Long pocketId = request.getPocketId();
        if (pocketId == null) return;

        sessionRegistry.subscribePocket(session, pocketId);
        telemetryService.recordPocketSubscription(session, pocketId, true);
        CollaboratorPresenceDto presence = presenceService.recordJoin(
                pocketId,
                userId,
                request.getUserName(),
                request.getAvatarUrl()
        );

        List<CollaboratorPresenceDto> collaborators = presenceService.getCollaborators(pocketId);

        // Broadcast join to all members in pocket
        RealtimeMessage joinMsg = RealtimeMessage.builder()
                .type("PRESENCE_JOIN")
                .pocketId(pocketId)
                .userId(userId)
                .userName(presence != null ? presence.getUserName() : request.getUserName())
                .avatarUrl(presence != null ? presence.getAvatarUrl() : request.getAvatarUrl())
                .action("Joined pocket")
                .timestamp(System.currentTimeMillis())
                .data(Map.of("collaborators", collaborators))
                .build();

        sessionRegistry.broadcastToPocket(pocketId, joinMsg, null);
    }

    private void handleLeavePocket(WebSocketSession session, RealtimeMessage request, Long userId) {
        Long pocketId = request.getPocketId();
        if (pocketId == null) return;

        sessionRegistry.unsubscribePocket(session, pocketId);
        telemetryService.recordPocketSubscription(session, pocketId, false);
        CollaboratorPresenceDto presence = presenceService.recordLeave(pocketId, userId);

        List<CollaboratorPresenceDto> remaining = presenceService.getCollaborators(pocketId);

        RealtimeMessage leaveMsg = RealtimeMessage.builder()
                .type("PRESENCE_LEAVE")
                .pocketId(pocketId)
                .userId(userId)
                .userName(presence != null ? presence.getUserName() : request.getUserName())
                .action("Left pocket")
                .timestamp(System.currentTimeMillis())
                .data(Map.of("collaborators", remaining))
                .build();

        sessionRegistry.broadcastToPocket(pocketId, leaveMsg, session);
    }

    private void handleTyping(WebSocketSession session, RealtimeMessage request, Long userId) {
        Long pocketId = request.getPocketId();
        if (pocketId == null) return;

        boolean isTyping = Boolean.TRUE.equals(request.getIsTyping());
        String action = request.getAction() != null ? request.getAction() : (isTyping ? "Editing..." : "Viewing pocket");

        CollaboratorPresenceDto presence = presenceService.recordTyping(pocketId, userId, action, isTyping);

        RealtimeMessage typingMsg = RealtimeMessage.builder()
                .type("PRESENCE_TYPING")
                .pocketId(pocketId)
                .userId(userId)
                .userName(presence != null ? presence.getUserName() : request.getUserName())
                .action(action)
                .isTyping(isTyping)
                .timestamp(System.currentTimeMillis())
                .build();

        // Broadcast typing indicator to others in the pocket room
        sessionRegistry.broadcastToPocket(pocketId, typingMsg, session);
    }

    private void handleHeartbeat(WebSocketSession session, RealtimeMessage request, Long userId) {
        Long pocketId = request.getPocketId();
        if (pocketId != null) {
            presenceService.recordHeartbeat(pocketId, userId);
        }
    }

    private void handleGetCollaborators(WebSocketSession session, RealtimeMessage request) {
        Long pocketId = request.getPocketId();
        if (pocketId == null) return;

        List<CollaboratorPresenceDto> collaborators = presenceService.getCollaborators(pocketId);
        RealtimeMessage response = RealtimeMessage.builder()
                .type("COLLABORATORS_LIST")
                .pocketId(pocketId)
                .timestamp(System.currentTimeMillis())
                .data(Map.of("collaborators", collaborators))
                .build();

        sessionRegistry.sendMessage(session, response);
    }

    @Override
    public void afterConnectionClosed(WebSocketSession session, CloseStatus status) {
        Long userId = sessionRegistry.getUserId(session);
        Set<Long> pockets = sessionRegistry.getPocketsForSession(session);

        for (Long pocketId : pockets) {
            CollaboratorPresenceDto presence = presenceService.recordLeave(pocketId, userId);
            List<CollaboratorPresenceDto> remaining = presenceService.getCollaborators(pocketId);

            RealtimeMessage leaveMsg = RealtimeMessage.builder()
                    .type("PRESENCE_LEAVE")
                    .pocketId(pocketId)
                    .userId(userId)
                    .userName(presence != null ? presence.getUserName() : "User #" + userId)
                    .action("Disconnected")
                    .timestamp(System.currentTimeMillis())
                    .data(Map.of("collaborators", remaining))
                    .build();

            sessionRegistry.broadcastToPocket(pocketId, leaveMsg, session);
        }

        sessionRegistry.unregisterSession(session);
        telemetryService.recordSessionDisconnected(session, userId);
    }

    @Override
    public void handleTransportError(WebSocketSession session, Throwable exception) {
        log.warn("WebSocket transport error for session {}: {}", session.getId(), exception.getMessage());
        telemetryService.recordTransportError(session, exception);
    }

    private Long extractUserId(WebSocketSession session) {
        URI uri = session.getUri();
        if (uri == null || uri.getQuery() == null) return null;

        String query = uri.getQuery();
        for (String param : query.split("&")) {
            String[] pair = param.split("=");
            if (pair.length == 2 && ("userId".equalsIgnoreCase(pair[0]) || "user_id".equalsIgnoreCase(pair[0]))) {
                try {
                    return Long.parseLong(pair[1]);
                } catch (NumberFormatException ignored) {}
            }
        }
        return null;
    }
}
