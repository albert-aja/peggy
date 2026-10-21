package com.peggy.business.education.dto;

import lombok.Data;

@Data
public class QuizQuestionDTO {
	private Long id;
	private Long lessonId;
	private Integer questionOrder;
	private String question;
	private String optionsJson;
	private Integer correctIndex;
	private String explanation;
}
