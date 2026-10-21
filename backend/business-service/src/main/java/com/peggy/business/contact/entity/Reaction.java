package com.peggy.business.contact.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.time.LocalDateTime;

/**
 * User reaction on a transaction, comment, pocket discussion, or activity.
 */
@Data
@TableName("reactions")
public class Reaction {

	@TableId(type = IdType.ASSIGN_ID)
	private Long id;

	private Long activityId;

	private Long pocketId;

	private String targetType;

	private Long targetId;

	private Long userId;

	private String reactionType;

	private LocalDateTime createTime;

	private LocalDateTime createdAt;
}

