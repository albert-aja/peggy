package com.peggy.business.dataquality.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class IssueLifecycleActionDTO {

	private String action; // ACKNOWLEDGE, RESOLVE, DISMISS, REOPEN
	private String note;
}
