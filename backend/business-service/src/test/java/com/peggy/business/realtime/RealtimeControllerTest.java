package com.peggy.business.realtime;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.peggy.business.realtime.controller.RealtimeController;
import com.peggy.business.realtime.dto.*;
import com.peggy.business.realtime.service.RealtimePresenceService;
import com.peggy.business.realtime.service.RealtimeSessionRegistry;
import com.peggy.business.realtime.service.RealtimeTelemetryService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;

import java.util.List;
import java.util.Map;

import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

public class RealtimeControllerTest {

    private MockMvc mockMvc;
    private RealtimeSessionRegistry sessionRegistry;
    private RealtimePresenceService presenceService;
    private RealtimeTelemetryService telemetryService;
    private ObjectMapper objectMapper;

    @BeforeEach
    void setUp() {
        sessionRegistry = mock(RealtimeSessionRegistry.class);
        presenceService = mock(RealtimePresenceService.class);
        telemetryService = mock(RealtimeTelemetryService.class);
        objectMapper = new ObjectMapper();

        RealtimeController controller = new RealtimeController(sessionRegistry, presenceService, telemetryService);
        mockMvc = MockMvcBuilders.standaloneSetup(controller).build();
    }

    @Test
    void testBroadcastNotificationEndpoint() throws Exception {
        when(sessionRegistry.sendToUser(eq(1L), any(RealtimeMessage.class))).thenReturn(true);

        RealtimeMessage req = RealtimeMessage.builder()
                .userId(1L)
                .type("TOAST")
                .title("New Transaction")
                .content("Expense Rp 50,000 at Supermarket")
                .build();

        mockMvc.perform(post("/api/realtime/notifications/broadcast")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(req)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data.delivered").value(true))
                .andExpect(jsonPath("$.data.title").value("New Transaction"));

        verify(sessionRegistry, times(1)).sendToUser(eq(1L), any(RealtimeMessage.class));
    }

    @Test
    void testGetPocketCollaboratorsEndpoint() throws Exception {
        CollaboratorPresenceDto dto = CollaboratorPresenceDto.builder()
                .pocketId(10L)
                .userId(2L)
                .userName("Sarah")
                .status("ONLINE")
                .action("Viewing pocket")
                .build();

        when(presenceService.getCollaborators(10L)).thenReturn(List.of(dto));

        mockMvc.perform(get("/api/realtime/presence/pocket/10"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data[0].userName").value("Sarah"))
                .andExpect(jsonPath("$.data[0].status").value("ONLINE"));
    }

    @Test
    void testGetStatusEndpoint() throws Exception {
        when(sessionRegistry.getActiveSessionsCount()).thenReturn(5);
        when(sessionRegistry.getConnectedUsersCount()).thenReturn(3);
        when(presenceService.getActiveRoomsCount()).thenReturn(2);
        when(presenceService.getTotalActiveCollaborators()).thenReturn(4);

        mockMvc.perform(get("/api/realtime/status"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data.activeWebSocketSessions").value(5))
                .andExpect(jsonPath("$.data.status").value("UP"));
    }

    @Test
    void testGetAdminTelemetryEndpoint() throws Exception {
        RealtimeTelemetryOverviewDto overview = RealtimeTelemetryOverviewDto.builder()
                .activeWebSocketSessions(8)
                .connectedUsers(6)
                .activePocketRooms(3)
                .totalActiveCollaborators(5)
                .totalMessagesIn(1250L)
                .totalMessagesOut(2400L)
                .totalErrors(0L)
                .inboundRatePerSec(12.5)
                .outboundRatePerSec(24.0)
                .peakConcurrentSessions(15)
                .uptimeSeconds(3600L)
                .serverStatus("HEALTHY")
                .throughputHistory(List.of(
                        ThroughputDataPointDto.builder()
                                .timestamp(System.currentTimeMillis())
                                .timeLabel("22:30:00")
                                .inboundPerSec(12L)
                                .outboundPerSec(24L)
                                .activeSessions(8)
                                .build()
                ))
                .activeSessions(List.of(
                        RealtimeSessionMetadataDto.builder()
                                .sessionId("sess-1")
                                .userId(101L)
                                .userName("Alice")
                                .status("CONNECTED")
                                .build()
                ))
                .build();

        when(telemetryService.getTelemetryOverview()).thenReturn(overview);

        mockMvc.perform(get("/api/realtime/admin/telemetry"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data.activeWebSocketSessions").value(8))
                .andExpect(jsonPath("$.data.serverStatus").value("HEALTHY"))
                .andExpect(jsonPath("$.data.activeSessions[0].sessionId").value("sess-1"));
    }

    @Test
    void testBroadcastAdminAnnouncementEndpoint() throws Exception {
        when(telemetryService.broadcastAdminAnnouncement(any(AdminBroadcastRequest.class)))
                .thenReturn(Map.of("delivered", 5, "type", "SYSTEM_ALERT", "title", "Maintenance notice"));

        AdminBroadcastRequest req = AdminBroadcastRequest.builder()
                .type("SYSTEM_ALERT")
                .title("Maintenance notice")
                .message("Scheduled database maintenance at 02:00 WIB")
                .priority("WARNING")
                .build();

        mockMvc.perform(post("/api/realtime/admin/broadcast")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(req)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data.delivered").value(5))
                .andExpect(jsonPath("$.data.title").value("Maintenance notice"));
    }

    @Test
    void testDisconnectSessionEndpoint() throws Exception {
        when(telemetryService.disconnectSession(eq("sess-abc"), anyString())).thenReturn(true);

        mockMvc.perform(post("/api/realtime/admin/sessions/sess-abc/disconnect")
                        .param("reason", "Admin manual disconnect"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data.sessionId").value("sess-abc"))
                .andExpect(jsonPath("$.data.disconnected").value(true));
    }

    @Test
    void testSimulateTrafficEndpoint() throws Exception {
        when(telemetryService.simulateTraffic(any(SimulateTrafficRequest.class)))
                .thenReturn(Map.of("simulatedMessages", 50, "mockClientsAdded", 3, "status", "SUCCESS"));

        SimulateTrafficRequest req = SimulateTrafficRequest.builder()
                .messageCount(50)
                .mockClients(3)
                .pocketId(101L)
                .build();

        mockMvc.perform(post("/api/realtime/admin/simulate-traffic")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(req)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data.simulatedMessages").value(50))
                .andExpect(jsonPath("$.data.status").value("SUCCESS"));
    }
}
