package com.peggy.business.contact.entity;

import com.baomidou.mybatisplus.annotation.TableField;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * Directional interaction affinity record between user_id and other_user_id.
 */
@Data
@TableName("recent_interactions")
public class RecentInteraction {

	@TableId
	private Long userId;

	private Long otherUserId;

	private LocalDateTime lastInteractedAt;

	private Integer interactionCount;

	private BigDecimal score;

	private LocalDateTime createTime;

	private LocalDateTime updateTime;
}
