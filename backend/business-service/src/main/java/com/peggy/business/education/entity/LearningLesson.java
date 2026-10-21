package com.peggy.business.education.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

@Data
@EqualsAndHashCode(callSuper = true)
@TableName("learning_lessons")
public class LearningLesson extends BaseEntity {
	private Long unitId;
	private Integer lessonOrder;
	private String title;
	private String summary;
	private String content;
	private Integer xpReward;
	private String type; // LESSON, QUIZ, CHALLENGE
}
