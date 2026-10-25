package com.peggy.business.common.timezone.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class TimezoneDescriptorDTO {
	private String id;
	private String name;
	private String region;
	private String currentOffset;
	private Integer rawOffsetMinutes;
}
