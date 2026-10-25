package com.peggy.business.realtime.controller;

import com.peggy.business.realtime.dto.CollaboratorPresenceDto;
import com.peggy.business.realtime.dto.RealtimeMessage;
import com.peggy.business.realtime.service.RealtimePresenceService;
import com.peggy.business.realtime.service.RealtimeSessionRegistry;
import com.peggy.shared.dto.BaseResponse;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.web.bind.annotation.*;

import java.util.HashMap;
import java.util.List;
import java.util.Map;

@Slf4j
@RestController
@RequestMapping("/api/realtime")
@RequiredArgsConstructor
public class RealtimeController {

    private final RealtimeSessionRegistry sessionRegistry;
    private final RealtimePresenceService presenceService;
    private final com.peggy.business.realtime.service.RealtimeTelemetryService telemetryService;

    /**
     * Broadcasts real-time push notification or toast alert to specific user.
     */
    @PostMapping("/notifications/broadcast")
    public BaseResponse<Map<String, Object>> broadcastNotification(@RequestBody RealtimeMessage message) {
        if (message.getType() == null || message.getType().isBlank()) {
            message.setType("TOAST");
        }
        if (message.getTimestamp() == null) {
            message.setTimestamp(System.currentTimeMillis());
        }

        boolean delivered = sessionRegistry.sendToUser(message.getUserId(), message);
        Map<String, Object> result = new HashMap<>();
        result.put("delivered", delivered);
        result.put("userId", message.getUserId());
        result.put("type", message.getType());
        result.put("title", message.getTitle());

        return BaseResponse.ok(result);
    }

    /**
     * Broadcasts collaborator presence event to pocket room.
     */
    @PostMapping("/presence/broadcast")
    public BaseResponse<Map<String, Object>> broadcastPresence(@RequestBody RealtimeMessage message) {
        if (message.getPocketId() == null) {
            return BaseResponse.error("pocketId is required");
        }
        if (message.getTimestamp() == null) {
            message.setTimestamp(System.currentTimeMillis());
        }

        sessionRegistry.broadcastToPocket(message.getPocketId(), message, null);
        return BaseResponse.ok(Map.of("broadcast", true, "pocketId", message.getPocketId()));
    }

    /**
     * Fetches current active collaborators in pocket.
     */
    @GetMapping("/presence/pocket/{pocketId}")
    public BaseResponse<List<CollaboratorPresenceDto>> getPocketCollaborators(@PathVariable("pocketId") Long pocketId) {
        List<CollaboratorPresenceDto> list = presenceService.getCollaborators(pocketId);
        return BaseResponse.ok(list);
    }

    /**
     * Real-time server telemetry status overview.
     */
    @GetMapping("/status")
    public BaseResponse<Map<String, Object>> getStatus() {
        Map<String, Object> status = new HashMap<>();
        status.put("activeWebSocketSessions", sessionRegistry.getActiveSessionsCount());
        status.put("connectedUsers", sessionRegistry.getConnectedUsersCount());
        status.put("activePocketRooms", presenceService.getActiveRoomsCount());
        status.put("totalActiveCollaborators", presenceService.getTotalActiveCollaborators());
        status.put("status", "UP");
        return BaseResponse.ok(status);
    }

    /**
     * Comprehensive real-time telemetry dashboard data feed.
     */
    @GetMapping("/admin/telemetry")
    public BaseResponse<com.peggy.business.realtime.dto.RealtimeTelemetryOverviewDto> getAdminTelemetry() {
        return BaseResponse.ok(telemetryService.getTelemetryOverview());
    }

    /**
     * Broadcast administrative announcement or toast banner to all connected clients or specific target.
     */
    @PostMapping("/admin/broadcast")
    public BaseResponse<Map<String, Object>> broadcastAdminAnnouncement(
            @RequestBody com.peggy.business.realtime.dto.AdminBroadcastRequest request) {
        Map<String, Object> result = telemetryService.broadcastAdminAnnouncement(request);
        return BaseResponse.ok(result);
    }

    /**
     * Forcibly terminate a connected WebSocket session.
     */
    @PostMapping("/admin/sessions/{sessionId}/disconnect")
    public BaseResponse<Map<String, Object>> disconnectSession(
            @PathVariable("sessionId") String sessionId,
            @RequestParam(value = "reason", required = false) String reason) {
        boolean disconnected = telemetryService.disconnectSession(sessionId, reason);
        Map<String, Object> result = new HashMap<>();
        result.put("sessionId", sessionId);
        result.put("disconnected", disconnected);
        result.put("reason", reason != null ? reason : "Disconnected by administrator");
        return BaseResponse.ok(result);
    }

    /**
     * Simulates burst traffic and mock socket sessions for testing and visualization.
     */
    @PostMapping("/admin/simulate-traffic")
    public BaseResponse<Map<String, Object>> simulateTraffic(
            @RequestBody(required = false) com.peggy.business.realtime.dto.SimulateTrafficRequest request) {
        if (request == null) {
            request = new com.peggy.business.realtime.dto.SimulateTrafficRequest();
        }
        Map<String, Object> result = telemetryService.simulateTraffic(request);
        return BaseResponse.ok(result);
    }
}
