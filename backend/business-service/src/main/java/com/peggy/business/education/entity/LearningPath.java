package com.peggy.business.education.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

@Data
@EqualsAndHashCode(callSuper = true)
@TableName("learning_paths")
public class LearningPath extends BaseEntity {
	private String title;
	private String description;
	private String icon;
	private String difficultyLevel; // BEGINNER, INTERMEDIATE, ADVANCED
	private Integer sortOrder;
	private Boolean isPublished;
	private Integer totalXp;
}
