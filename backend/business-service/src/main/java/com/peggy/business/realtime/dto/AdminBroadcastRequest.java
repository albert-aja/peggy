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
public class AdminBroadcastRequest implements Serializable {
    private static final long serialVersionUID = 1L;

    /**
     * TOAST, NOTIFICATION, SYSTEM_ALERT, BANNER
     */
    private String type;
    private String title;
    private String message;
    /**
     * NORMAL, WARNING, URGENT
     */
    private String priority;
    private Long targetPocketId;
    private Long targetUserId;
}
