package com.peggy.business.pocket.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class ActivityReactionDTO {

	private String reactionType;
	private int count;
	private boolean userReacted;
}
