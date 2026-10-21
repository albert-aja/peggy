package com.peggy.business.education.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

@Data
@EqualsAndHashCode(callSuper = true)
@TableName("quiz_questions")
public class QuizQuestion extends BaseEntity {
	private Long lessonId;
	private Integer questionOrder;
	private String question;
	private String optionsJson; // JSON array of options e.g. ["A", "B", "C"]
	private Integer correctIndex;
	private String explanation;
}
