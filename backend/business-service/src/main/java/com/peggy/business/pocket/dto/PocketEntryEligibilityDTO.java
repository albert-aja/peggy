package com.peggy.business.pocket.dto;

import lombok.Data;
import java.util.List;

@Data
public class PocketEntryEligibilityDTO {
	private boolean eligible;
	private String reason;
	private Long roleId;
	private String roleName;
	private String capability = "transactions:write";
	private boolean capabilityGranted;
	private List<String> allowedTransactionTypes = List.of();
	private PocketDTO pocket;
}
