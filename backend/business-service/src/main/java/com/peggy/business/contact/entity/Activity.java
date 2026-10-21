package com.peggy.business.contact.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.time.LocalDateTime;

/**
 * Social activity log entry for pockets and user interactions.
 */
@Data
@TableName("activities")
public class Activity {

	@TableId(type = IdType.ASSIGN_ID)
	private Long id;

	private Long pocketId;

	private Long actorUserId;

	private String eventType;

	private String entityType;

	private Long entityId;

	private String metadata;

	private LocalDateTime createdAt;
}
