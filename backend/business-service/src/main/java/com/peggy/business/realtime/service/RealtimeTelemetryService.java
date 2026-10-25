package com.peggy.business.realtime.service;

import com.peggy.business.realtime.dto.*;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.web.socket.WebSocketSession;

import java.net.InetSocketAddress;
import java.time.Instant;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.*;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.ConcurrentLinkedDeque;
import java.util.concurrent.atomic.AtomicInteger;
import java.util.concurrent.atomic.AtomicLong;

@Slf4j
@Service
@RequiredArgsConstructor
public class RealtimeTelemetryService {

    private final RealtimeSessionRegistry sessionRegistry;
    private final RealtimePresenceService presenceService;

    private final AtomicLong totalMessagesIn = new AtomicLong(0);
    private final AtomicLong totalMessagesOut = new AtomicLong(0);
    private final AtomicLong totalErrors = new AtomicLong(0);
    private final AtomicInteger peakConcurrentSessions = new AtomicInteger(0);

    private final AtomicLong currentSecondIn = new AtomicLong(0);
    private final AtomicLong currentSecondOut = new AtomicLong(0);

    private final long startupTime = System.currentTimeMillis();
    private static final int MAX_EVENT_LOG_SIZE = 100;
    private static final int MAX_THROUGHPUT_HISTORY_SIZE = 30;

    private static final DateTimeFormatter TIME_FORMATTER = DateTimeFormatter.ofPattern("HH:mm:ss")
            .withZone(ZoneId.systemDefault());

    private final Map<String, RealtimeSessionMetadataDto> sessionMetadataMap = new ConcurrentHashMap<>();
    private final ConcurrentLinkedDeque<RealtimeTelemetryEventDto> eventLog = new ConcurrentLinkedDeque<>();
    private final ConcurrentLinkedDeque<ThroughputDataPointDto> throughputHistory = new ConcurrentLinkedDeque<>();

    private volatile double lastCalculatedInboundRate = 0.0;
    private volatile double lastCalculatedOutboundRate = 0.0;

    @Scheduled(fixedRate = 1000)
    public void recordThroughputTick() {
        long inCount = currentSecondIn.getAndSet(0);
        long outCount = currentSecondOut.getAndSet(0);
        lastCalculatedInboundRate = inCount;
        lastCalculatedOutboundRate = outCount;

        int activeSessions = sessionRegistry.getActiveSessionsCount();
        if (activeSessions > peakConcurrentSessions.get()) {
            peakConcurrentSessions.set(activeSessions);
        }

        long now = System.currentTimeMillis();
        ThroughputDataPointDto point = ThroughputDataPointDto.builder()
                .timestamp(now)
                .timeLabel(TIME_FORMATTER.format(Instant.ofEpochMilli(now)))
                .inboundPerSec(inCount)
                .outboundPerSec(outCount)
                .activeSessions(activeSessions)
                .build();

        throughputHistory.addLast(point);
        while (throughputHistory.size() > MAX_THROUGHPUT_HISTORY_SIZE) {
            throughputHistory.pollFirst();
        }
    }

    public void recordSessionConnected(WebSocketSession session, Long userId) {
        if (session == null) return;
        String sessionId = session.getId();
        long now = System.currentTimeMillis();

        String remoteAddress = "unknown";
        try {
            InetSocketAddress address = session.getRemoteAddress();
            if (address != null) {
                remoteAddress = address.getHostString() + ":" + address.getPort();
            }
        } catch (Exception ignored) {}

        RealtimeSessionMetadataDto meta = RealtimeSessionMetadataDto.builder()
                .sessionId(sessionId)
                .userId(userId)
                .userName(userId != null ? "User #" + userId : "Anonymous")
                .remoteAddress(remoteAddress)
                .connectedAt(now)
                .lastActiveAt(now)
                .durationSeconds(0L)
                .messagesIn(0L)
                .messagesOut(1L) // Initial welcome ACK sent
                .subscribedPockets(new HashSet<>())
                .status("CONNECTED")
                .build();

        sessionMetadataMap.put(sessionId, meta);

        int currentActive = sessionRegistry.getActiveSessionsCount() + 1;
        if (currentActive > peakConcurrentSessions.get()) {
            peakConcurrentSessions.set(currentActive);
        }

        recordEvent("CONNECT", sessionId, userId, null,
                "Client connected from " + remoteAddress + " (userId: " + (userId != null ? userId : "none") + ")",
                "SUCCESS");
    }

    public void recordSessionDisconnected(WebSocketSession session, Long userId) {
        if (session == null) return;
        String sessionId = session.getId();
        RealtimeSessionMetadataDto meta = sessionMetadataMap.remove(sessionId);

        long duration = meta != null ? (System.currentTimeMillis() - meta.getConnectedAt()) / 1000 : 0;
        recordEvent("DISCONNECT", sessionId, userId, null,
                "Client disconnected after " + duration + "s (userId: " + (userId != null ? userId : "none") + ")",
                "INFO");
    }

    public void recordMessageIn(WebSocketSession session, RealtimeMessage message) {
        totalMessagesIn.incrementAndGet();
        currentSecondIn.incrementAndGet();

        if (session != null) {
            RealtimeSessionMetadataDto meta = sessionMetadataMap.get(session.getId());
            if (meta != null) {
                meta.setMessagesIn((meta.getMessagesIn() != null ? meta.getMessagesIn() : 0) + 1);
                meta.setLastActiveAt(System.currentTimeMillis());
                if (message != null && message.getUserName() != null && !message.getUserName().isBlank()) {
                    meta.setUserName(message.getUserName());
                }
            }
        }

        String type = message != null && message.getType() != null ? message.getType() : "UNKNOWN";
        Long pocketId = message != null ? message.getPocketId() : null;
        Long userId = message != null ? message.getUserId() : (session != null ? sessionRegistry.getUserId(session) : null);

        recordEvent("MESSAGE_IN", session != null ? session.getId() : "internal", userId, pocketId,
                "Inbound [" + type + "]" + (pocketId != null ? " pocket #" + pocketId : ""),
                "INFO");
    }

    public void recordMessageOut(WebSocketSession session, RealtimeMessage message) {
        totalMessagesOut.incrementAndGet();
        currentSecondOut.incrementAndGet();

        if (session != null) {
            RealtimeSessionMetadataDto meta = sessionMetadataMap.get(session.getId());
            if (meta != null) {
                meta.setMessagesOut((meta.getMessagesOut() != null ? meta.getMessagesOut() : 0) + 1);
                meta.setLastActiveAt(System.currentTimeMillis());
            }
        }

        String type = message != null && message.getType() != null ? message.getType() : "UNKNOWN";
        Long pocketId = message != null ? message.getPocketId() : null;
        Long userId = message != null ? message.getUserId() : (session != null ? sessionRegistry.getUserId(session) : null);

        recordEvent("MESSAGE_OUT", session != null ? session.getId() : "broadcast", userId, pocketId,
                "Outbound [" + type + "]" + (pocketId != null ? " pocket #" + pocketId : ""),
                "INFO");
    }

    public void recordPocketSubscription(WebSocketSession session, Long pocketId, boolean subscribed) {
        if (session != null && pocketId != null) {
            RealtimeSessionMetadataDto meta = sessionMetadataMap.get(session.getId());
            if (meta != null) {
                if (meta.getSubscribedPockets() == null) {
                    meta.setSubscribedPockets(new HashSet<>());
                }
                if (subscribed) {
                    meta.getSubscribedPockets().add(pocketId);
                } else {
                    meta.getSubscribedPockets().remove(pocketId);
                }
            }
        }
    }

    public void recordTransportError(WebSocketSession session, Throwable exception) {
        totalErrors.incrementAndGet();
        String sessionId = session != null ? session.getId() : "unknown";
        String msg = exception != null ? exception.getMessage() : "Unknown transport error";
        recordEvent("ERROR", sessionId, null, null, "Transport error: " + msg, "ERROR");
    }

    public void recordEvent(String type, String sessionId, Long userId, Long pocketId, String details, String level) {
        long now = System.currentTimeMillis();
        RealtimeTelemetryEventDto event = RealtimeTelemetryEventDto.builder()
                .id(UUID.randomUUID().toString().substring(0, 8))
                .timestamp(now)
                .timeFormatted(TIME_FORMATTER.format(Instant.ofEpochMilli(now)))
                .type(type)
                .sessionId(sessionId)
                .userId(userId)
                .pocketId(pocketId)
                .details(details)
                .level(level != null ? level : "INFO")
                .build();

        eventLog.addFirst(event);
        while (eventLog.size() > MAX_EVENT_LOG_SIZE) {
            eventLog.pollLast();
        }
    }

    public RealtimeTelemetryOverviewDto getTelemetryOverview() {
        long now = System.currentTimeMillis();
        long uptimeSeconds = (now - startupTime) / 1000;

        int activeSessionsCount = sessionRegistry.getActiveSessionsCount();
        int connectedUsersCount = sessionRegistry.getConnectedUsersCount();
        int activeRoomsCount = presenceService.getActiveRoomsCount();
        int activeCollaborators = presenceService.getTotalActiveCollaborators();

        // Refresh duration on active sessions list
        List<RealtimeSessionMetadataDto> activeSessionsList = new ArrayList<>();
        for (RealtimeSessionMetadataDto meta : sessionMetadataMap.values()) {
            if (meta.getConnectedAt() != null) {
                meta.setDurationSeconds((now - meta.getConnectedAt()) / 1000);
            }
            activeSessionsList.add(meta);
        }

        // Sort active sessions by connectedAt descending
        activeSessionsList.sort((a, b) -> Long.compare(
                b.getConnectedAt() != null ? b.getConnectedAt() : 0,
                a.getConnectedAt() != null ? a.getConnectedAt() : 0));

        // Get presence rooms
        List<PocketRoomPresenceDto> presenceRooms = presenceService.getAllPocketRoomPresence();

        // Get recent events (copy of eventLog)
        List<RealtimeTelemetryEventDto> recentEvents = new ArrayList<>(eventLog);

        // Throughput history
        List<ThroughputDataPointDto> history = new ArrayList<>(throughputHistory);
        if (history.isEmpty()) {
            // Seed initial point
            history.add(ThroughputDataPointDto.builder()
                    .timestamp(now)
                    .timeLabel(TIME_FORMATTER.format(Instant.ofEpochMilli(now)))
                    .inboundPerSec(0L)
                    .outboundPerSec(0L)
                    .activeSessions(activeSessionsCount)
                    .build());
        }

        return RealtimeTelemetryOverviewDto.builder()
                .activeWebSocketSessions(activeSessionsCount)
                .connectedUsers(connectedUsersCount)
                .activePocketRooms(activeRoomsCount)
                .totalActiveCollaborators(activeCollaborators)
                .totalMessagesIn(totalMessagesIn.get())
                .totalMessagesOut(totalMessagesOut.get())
                .totalErrors(totalErrors.get())
                .inboundRatePerSec(lastCalculatedInboundRate)
                .outboundRatePerSec(lastCalculatedOutboundRate)
                .peakConcurrentSessions(Math.max(peakConcurrentSessions.get(), activeSessionsCount))
                .uptimeSeconds(uptimeSeconds)
                .serverStatus("HEALTHY")
                .throughputHistory(history)
                .activeSessions(activeSessionsList)
                .presenceRooms(presenceRooms)
                .recentEvents(recentEvents)
                .build();
    }

    public Map<String, Object> broadcastAdminAnnouncement(AdminBroadcastRequest req) {
        if (req == null) return Map.of("delivered", 0);

        String type = req.getType() != null && !req.getType().isBlank() ? req.getType().toUpperCase() : "SYSTEM_ALERT";
        String title = req.getTitle() != null ? req.getTitle() : "System Announcement";
        String message = req.getMessage() != null ? req.getMessage() : "";
        String priority = req.getPriority() != null ? req.getPriority().toUpperCase() : "NORMAL";

        RealtimeMessage broadcastMsg = RealtimeMessage.builder()
                .type(type)
                .title(title)
                .content(message)
                .priority(priority)
                .pocketId(req.getTargetPocketId())
                .userId(req.getTargetUserId())
                .timestamp(System.currentTimeMillis())
                .data(Map.of("adminBroadcast", true, "level", priority))
                .build();

        int delivered = 0;
        if (req.getTargetUserId() != null) {
            boolean sent = sessionRegistry.sendToUser(req.getTargetUserId(), broadcastMsg);
            delivered = sent ? 1 : 0;
            if (sent) totalMessagesOut.incrementAndGet();
        } else if (req.getTargetPocketId() != null) {
            sessionRegistry.broadcastToPocket(req.getTargetPocketId(), broadcastMsg, null);
            delivered = presenceService.getCollaborators(req.getTargetPocketId()).size();
            totalMessagesOut.addAndGet(delivered);
        } else {
            delivered = sessionRegistry.broadcastToAll(broadcastMsg);
            totalMessagesOut.addAndGet(delivered);
        }

        recordEvent("ADMIN_BROADCAST", "console", req.getTargetUserId(), req.getTargetPocketId(),
                "Broadcast [" + type + " - " + priority + "] \"" + title + "\" to " + delivered + " recipients",
                "SUCCESS");

        Map<String, Object> result = new HashMap<>();
        result.put("delivered", delivered);
        result.put("type", type);
        result.put("title", title);
        result.put("timestamp", System.currentTimeMillis());
        return result;
    }

    public boolean disconnectSession(String sessionId, String reason) {
        boolean ok = sessionRegistry.disconnectSession(sessionId, reason);
        if (ok) {
            recordEvent("FORCE_DISCONNECT", sessionId, null, null,
                    "Admin disconnected session: " + (reason != null ? reason : "No reason provided"),
                    "WARN");
        }
        return ok;
    }

    public Map<String, Object> simulateTraffic(SimulateTrafficRequest req) {
        int count = req.getMessageCount() != null ? Math.min(Math.max(req.getMessageCount(), 1), 500) : 25;
        int mockClients = req.getMockClients() != null ? Math.min(Math.max(req.getMockClients(), 0), 10) : 3;
        Long pocketId = req.getPocketId() != null ? req.getPocketId() : 101L;

        // Simulate mock clients joining presence
        List<String> names = List.of("Budi Santoso", "Siti Rahma", "Ahmad Fauzi", "Dewi Lestari", "Rian Hidayat");
        for (int i = 0; i < mockClients; i++) {
            Long mockUserId = 9000L + i;
            String name = names.get(i % names.size());
            presenceService.recordJoin(pocketId, mockUserId, name, null);
            if (i % 2 == 0) {
                presenceService.recordTyping(pocketId, mockUserId, "Calculating pocket budget...", true);
            }
        }

        // Simulate throughput burst
        totalMessagesIn.addAndGet(count);
        totalMessagesOut.addAndGet(count * 2L);
        currentSecondIn.addAndGet(count);
        currentSecondOut.addAndGet(count * 2L);

        recordEvent("SIMULATION", "sim-engine", null, pocketId,
                "Simulated burst traffic: " + count + " in-msgs, " + (count * 2) + " out-msgs, " + mockClients + " mock clients in pocket #" + pocketId,
                "INFO");

        Map<String, Object> result = new HashMap<>();
        result.put("simulatedMessages", count);
        result.put("mockClientsAdded", mockClients);
        result.put("pocketId", pocketId);
        result.put("status", "SUCCESS");
        return result;
    }
}
