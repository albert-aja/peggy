package com.peggy.business.education.dto;

import lombok.Data;
import java.util.List;

@Data
public class LearningPathDetailDTO {
	private Long id;
	private String title;
	private String description;
	private String icon;
	private String difficultyLevel;
	private Integer sortOrder;
	private Boolean isPublished;
	private Integer totalXp;
	private List<LearningUnitDetailDTO> units;
}
