package com.peggy.base.discovery.sp2kp.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.ArrayList;
import java.util.List;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class HarImportResultDTO {
	private int totalEntriesInFile;
	private int matchingRequestsFound;
	private int newEndpointsAdded;
	private int existingEndpointsUpdated;
	private int changeEventsRecorded;
	private String fileName;

	@Builder.Default
	private List<String> importedEndpoints = new ArrayList<>();

	@Builder.Default
	private List<String> warnings = new ArrayList<>();
}
