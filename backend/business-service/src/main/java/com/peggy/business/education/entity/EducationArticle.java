package com.peggy.business.education.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

@Data
@EqualsAndHashCode(callSuper = true)
@TableName("education_articles")
public class EducationArticle extends BaseEntity {
	private String title;
	private String category;
	private String summary;
	private String content;
	private Integer readTimeMinutes;
	private String status;
	private String icon;
}
