package com.peggy.base.masterdata.dto;

import jakarta.validation.constraints.NotNull;
import lombok.Data;

/**
 * Data transfer object for {@code MerchantTagRelation} entity.
 */
@Data
public class MerchantTagRelationDTO {

	private Long id;

	@NotNull
	private Long merchantId;

	@NotNull
	private Long tagId;
}
