package com.peggy.business.common.timezone.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class CurrentTimezoneInfoDTO {
	private String zoneId;
	private String displayName;
	private LocalDateTime utcTime;
	private LocalDateTime localTime;
	private String offset;
}
