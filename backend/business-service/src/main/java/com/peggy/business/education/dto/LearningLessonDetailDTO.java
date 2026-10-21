package com.peggy.business.education.dto;

import lombok.Data;
import java.util.List;

@Data
public class LearningLessonDetailDTO {
	private Long id;
	private Long unitId;
	private Integer lessonOrder;
	private String title;
	private String summary;
	private String content;
	private Integer xpReward;
	private String type;
	private Boolean isCompleted;
	private List<QuizQuestionDTO> questions;
}
