package com.peggy.business.realtime.dto;

import com.fasterxml.jackson.annotation.JsonInclude;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.io.Serializable;
import java.util.Set;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@JsonInclude(JsonInclude.Include.NON_NULL)
public class RealtimeSessionMetadataDto implements Serializable {
    private static final long serialVersionUID = 1L;

    private String sessionId;
    private Long userId;
    private String userName;
    private String remoteAddress;
    private Long connectedAt;
    private Long lastActiveAt;
    private Long durationSeconds;
    private Long messagesIn;
    private Long messagesOut;
    private Set<Long> subscribedPockets;
    private String status;
}
