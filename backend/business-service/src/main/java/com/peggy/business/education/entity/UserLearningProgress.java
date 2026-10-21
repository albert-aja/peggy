package com.peggy.business.education.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;
import java.time.LocalDateTime;

@Data
@EqualsAndHashCode(callSuper = true)
@TableName("user_learning_progress")
public class UserLearningProgress extends BaseEntity {
	private Long userId;
	private Long lessonId;
	private Integer earnedXp;
	private Boolean isCompleted;
	private LocalDateTime completedAt;
}
