package com.peggy.business.infrastructure.telemetry.sla.dto;

import com.peggy.business.infrastructure.telemetry.sla.SlaProbeStatus;
import com.peggy.business.infrastructure.telemetry.sla.SlaTarget;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.io.Serializable;

/**
 * Individual data point recorded during a synthetic probe cycle.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class ProbeSampleDTO implements Serializable {
	private String id;
	private SlaTarget target;
	private String targetDisplayName;
	private String timestamp;
	private double latencyMs;
	private int statusCode;
	private SlaProbeStatus status;
	private String message;
	private boolean synthetic;
}
