package com.peggy.business.contact.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.time.LocalDateTime;

/**
 * Comment or reply on a transaction, pocket discussion, or activity.
 */
@Data
@TableName("comments")
public class Comment {

	@TableId(type = IdType.ASSIGN_ID)
	private Long id;

	private Long activityId;

	private Long pocketId;

	private String targetType;

	private Long targetId;

	private Long parentId;

	private Long authorUserId;

	private String content;

	private Integer deleted;

	private LocalDateTime createTime;

	private LocalDateTime updateTime;

	private LocalDateTime createdAt;
}

