package com.peggy.business.realtime.dto;

import com.fasterxml.jackson.annotation.JsonInclude;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.io.Serializable;
import java.util.List;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@JsonInclude(JsonInclude.Include.NON_NULL)
public class RealtimeTelemetryOverviewDto implements Serializable {
    private static final long serialVersionUID = 1L;

    // KPI Metrics
    private Integer activeWebSocketSessions;
    private Integer connectedUsers;
    private Integer activePocketRooms;
    private Integer totalActiveCollaborators;
    private Long totalMessagesIn;
    private Long totalMessagesOut;
    private Long totalErrors;
    private Double inboundRatePerSec;
    private Double outboundRatePerSec;
    private Integer peakConcurrentSessions;
    private Long uptimeSeconds;
    private String serverStatus;

    // Charts & Lists
    private List<ThroughputDataPointDto> throughputHistory;
    private List<RealtimeSessionMetadataDto> activeSessions;
    private List<PocketRoomPresenceDto> presenceRooms;
    private List<RealtimeTelemetryEventDto> recentEvents;
}
