package com.peggy.business.pocket.dto;

import jakarta.validation.constraints.NotBlank;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class ToggleReactionRequest {

	@NotBlank(message = "reactionType is required")
	private String reactionType; // 'LIKE', 'HEART', 'CLAP', etc.
}
