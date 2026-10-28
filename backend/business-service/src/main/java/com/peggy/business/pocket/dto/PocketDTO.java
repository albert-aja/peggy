package com.peggy.business.pocket.dto;

import com.fasterxml.jackson.annotation.JsonProperty;
import jakarta.validation.constraints.NotBlank;
import lombok.Data;

import java.math.BigDecimal;
import java.util.List;

/**
 * Data transfer object for {@code Pocket} entity.
 */
@Data
public class PocketDTO {

	private Long id;

	@JsonProperty("user_id")
	private Long userId;

	@NotBlank
	private String name;

	@NotBlank
	private String type;

	private BigDecimal balance;
	private String currency;

	@JsonProperty("is_shared")
	private boolean shared;

	@JsonProperty("member_count")
	private int memberCount = 1;

	@JsonProperty("institution_id")
	private Long institutionId;

	private List<InviteeInputDTO> invitees;

	public void setLabel(String label) {
		if (this.name == null && label != null) {
			this.name = label;
		}
	}

	public String getLabel() {
		return this.name;
	}

	public void setUserId(Long userId) {
		this.userId = userId;
	}
}
