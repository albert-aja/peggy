package com.peggy.business.education.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

@Data
@EqualsAndHashCode(callSuper = true)
@TableName("learning_units")
public class LearningUnit extends BaseEntity {
	private Long pathId;
	private Integer unitOrder;
	private String title;
	private String description;
	private Integer totalXp;
}
