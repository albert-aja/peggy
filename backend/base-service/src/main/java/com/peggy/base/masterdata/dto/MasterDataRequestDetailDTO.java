package com.peggy.base.masterdata.dto;

import lombok.Data;
import lombok.EqualsAndHashCode;

import java.util.List;

/**
 * Detailed view of a Master Data Request, including candidate duplicates,
 * linked pending pocket intent, and resolved master data entity.
 */
@Data
@EqualsAndHashCode(callSuper = true)
public class MasterDataRequestDetailDTO extends MasterDataRequestDTO {

	private List<MerchantDuplicateCandidateDTO> possibleDuplicates;
	private PendingPocketIntentDTO pendingIntent;
	private Object resultEntity;
}
