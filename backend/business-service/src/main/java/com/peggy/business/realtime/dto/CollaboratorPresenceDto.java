package com.peggy.business.realtime.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.io.Serializable;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class CollaboratorPresenceDto implements Serializable {
    private static final long serialVersionUID = 1L;

    private Long userId;
    private String userName;
    private String avatarUrl;
    private Long pocketId;
    /**
     * ONLINE, TYPING, IDLE, OFFLINE
     */
    private String status;
    private String action;
    private Long lastActiveTime;
}
