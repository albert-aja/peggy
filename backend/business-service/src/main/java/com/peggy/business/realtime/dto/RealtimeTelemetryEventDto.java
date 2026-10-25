package com.peggy.business.realtime.dto;

import com.fasterxml.jackson.annotation.JsonInclude;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.io.Serializable;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@JsonInclude(JsonInclude.Include.NON_NULL)
public class RealtimeTelemetryEventDto implements Serializable {
    private static final long serialVersionUID = 1L;

    private String id;
    private Long timestamp;
    private String timeFormatted;
    /**
     * CONNECT, DISCONNECT, JOIN_ROOM, LEAVE_ROOM, MESSAGE_IN, MESSAGE_OUT,
     * HEARTBEAT, TYPING, ADMIN_BROADCAST, FORCE_DISCONNECT, ERROR, SIMULATION
     */
    private String type;
    private String sessionId;
    private Long userId;
    private String userName;
    private Long pocketId;
    private String details;
    /**
     * INFO, SUCCESS, WARN, ERROR
     */
    private String level;
}
