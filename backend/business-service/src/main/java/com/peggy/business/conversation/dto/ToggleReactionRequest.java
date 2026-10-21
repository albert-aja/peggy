package com.peggy.business.conversation.dto;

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

	@NotBlank(message = "Reaction type cannot be blank")
	private String reactionType;
}
