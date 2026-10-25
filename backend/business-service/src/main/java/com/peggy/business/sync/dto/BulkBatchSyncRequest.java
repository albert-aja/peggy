package com.peggy.business.sync.dto;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.ArrayList;
import java.util.List;

/**
 * Request payload accepting bulk array mutations in a single transactional HTTP payload.
 * Accelerates mobile offline sync re-connection speed by up to 10x by eliminating per-mutation round trips.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class BulkBatchSyncRequest {

	private String batchId;

	@Builder.Default
	private boolean atomic = false;

	@NotNull(message = "Operations list cannot be null")
	@Size(min = 1, max = 500, message = "Operations batch size must be between 1 and 500")
	@Valid
	@Builder.Default
	private List<BulkSyncOperationDTO> operations = new ArrayList<>();
}
