package com.peggy.business.realtime;

import com.peggy.business.realtime.dto.*;
import com.peggy.business.realtime.service.RealtimePresenceService;
import com.peggy.business.realtime.service.RealtimeSessionRegistry;
import com.peggy.business.realtime.service.RealtimeTelemetryService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.web.socket.WebSocketSession;

import java.net.InetSocketAddress;
import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

public class RealtimeTelemetryServiceTest {

    private RealtimeSessionRegistry sessionRegistry;
    private RealtimePresenceService presenceService;
    private RealtimeTelemetryService telemetryService;

    @BeforeEach
    void setUp() {
        sessionRegistry = mock(RealtimeSessionRegistry.class);
        presenceService = mock(RealtimePresenceService.class);
        telemetryService = new RealtimeTelemetryService(sessionRegistry, presenceService);
    }

    @Test
    void testSessionLifecycleAndMetricsTracking() {
        WebSocketSession session = mock(WebSocketSession.class);
        when(session.getId()).thenReturn("sess-test-1");
        when(session.getRemoteAddress()).thenReturn(new InetSocketAddress("127.0.0.1", 54321));
        when(sessionRegistry.getActiveSessionsCount()).thenReturn(1);
        when(sessionRegistry.getConnectedUsersCount()).thenReturn(1);

        telemetryService.recordSessionConnected(session, 100L);

        RealtimeTelemetryOverviewDto overview = telemetryService.getTelemetryOverview();
        assertNotNull(overview);
        assertEquals(1, overview.getActiveWebSocketSessions());
        assertEquals(1, overview.getActiveSessions().size());
        assertEquals("sess-test-1", overview.getActiveSessions().get(0).getSessionId());
        assertEquals(100L, overview.getActiveSessions().get(0).getUserId());

        // Test Message In
        RealtimeMessage inMsg = RealtimeMessage.builder()
                .type("PING")
                .userId(100L)
                .userName("Tester")
                .build();
        telemetryService.recordMessageIn(session, inMsg);

        // Test Message Out
        RealtimeMessage outMsg = RealtimeMessage.builder()
                .type("PONG")
                .userId(100L)
                .build();
        telemetryService.recordMessageOut(session, outMsg);

        // Test Throughput Tick
        telemetryService.recordThroughputTick();

        RealtimeTelemetryOverviewDto updated = telemetryService.getTelemetryOverview();
        assertEquals(1L, updated.getTotalMessagesIn());
        assertEquals(1L, updated.getTotalMessagesOut());
        assertEquals(1.0, updated.getInboundRatePerSec());
        assertEquals(1.0, updated.getOutboundRatePerSec());
        assertFalse(updated.getThroughputHistory().isEmpty());

        // Test Disconnect
        telemetryService.recordSessionDisconnected(session, 100L);
        RealtimeTelemetryOverviewDto afterDisconnect = telemetryService.getTelemetryOverview();
        assertEquals(0, afterDisconnect.getActiveSessions().size());
        assertFalse(afterDisconnect.getRecentEvents().isEmpty());
    }

    @Test
    void testBroadcastAdminAnnouncement() {
        when(sessionRegistry.broadcastToAll(any(RealtimeMessage.class))).thenReturn(4);

        AdminBroadcastRequest req = AdminBroadcastRequest.builder()
                .type("SYSTEM_ALERT")
                .title("Maintenance Notice")
                .message("Server restarting in 5 minutes")
                .priority("URGENT")
                .build();

        Map<String, Object> result = telemetryService.broadcastAdminAnnouncement(req);
        assertEquals(4, result.get("delivered"));
        assertEquals("SYSTEM_ALERT", result.get("type"));

        RealtimeTelemetryOverviewDto overview = telemetryService.getTelemetryOverview();
        assertEquals(4L, overview.getTotalMessagesOut());
    }

    @Test
    void testSimulateTraffic() {
        SimulateTrafficRequest req = SimulateTrafficRequest.builder()
                .messageCount(30)
                .mockClients(2)
                .pocketId(200L)
                .build();

        Map<String, Object> result = telemetryService.simulateTraffic(req);
        assertEquals("SUCCESS", result.get("status"));
        assertEquals(30, result.get("simulatedMessages"));

        RealtimeTelemetryOverviewDto overview = telemetryService.getTelemetryOverview();
        assertEquals(30L, overview.getTotalMessagesIn());
        assertEquals(60L, overview.getTotalMessagesOut());

        verify(presenceService, times(2)).recordJoin(eq(200L), anyLong(), anyString(), isNull());
    }

    @Test
    void testForceDisconnectSession() {
        when(sessionRegistry.disconnectSession("sess-999", "Security breach")).thenReturn(true);

        boolean disconnected = telemetryService.disconnectSession("sess-999", "Security breach");
        assertTrue(disconnected);
        verify(sessionRegistry, times(1)).disconnectSession("sess-999", "Security breach");
    }
}
