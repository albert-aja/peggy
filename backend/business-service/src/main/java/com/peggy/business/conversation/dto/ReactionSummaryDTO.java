package com.peggy.business.conversation.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.List;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class ReactionSummaryDTO {
	private String reactionType;
	private int count;
	private boolean userReacted;
	private List<ReactorDTO> reactors;
}
