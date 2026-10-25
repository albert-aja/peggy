package com.peggy.business.realtime.dto;

import com.fasterxml.jackson.annotation.JsonInclude;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.io.Serializable;
import java.util.Map;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@JsonInclude(JsonInclude.Include.NON_NULL)
public class RealtimeMessage implements Serializable {
    private static final long serialVersionUID = 1L;

    /**
     * Message type:
     * NOTIFICATION, TOAST, PRESENCE_JOIN, PRESENCE_LEAVE, PRESENCE_HEARTBEAT, PRESENCE_TYPING,
     * SUBSCRIBE_POCKET, UNSUBSCRIBE_POCKET, PING, PONG, ACK, ERROR
     */
    private String type;

    private String channel;
    private Long userId;
    private String userName;
    private String avatarUrl;
    private Long pocketId;

    private String title;
    private String content;
    private String category;
    private String priority;
    private String action;
    private Boolean isTyping;

    private Long timestamp;
    private Map<String, Object> data;
}
