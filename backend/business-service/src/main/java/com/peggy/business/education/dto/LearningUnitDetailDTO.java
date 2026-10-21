package com.peggy.business.education.dto;

import lombok.Data;
import java.util.List;

@Data
public class LearningUnitDetailDTO {
	private Long id;
	private Long pathId;
	private Integer unitOrder;
	private String title;
	private String description;
	private Integer totalXp;
	private List<LearningLessonDetailDTO> lessons;
}
