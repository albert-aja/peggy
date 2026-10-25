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
public class ThroughputDataPointDto implements Serializable {
    private static final long serialVersionUID = 1L;

    private Long timestamp;
    private String timeLabel;
    private Long inboundPerSec;
    private Long outboundPerSec;
    private Integer activeSessions;
}
