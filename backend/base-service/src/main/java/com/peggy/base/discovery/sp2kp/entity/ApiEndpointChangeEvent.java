package com.peggy.base.discovery.sp2kp.entity;

import com.baomidou.mybatisplus.annotation.*;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.io.Serializable;
import java.time.LocalDateTime;

/**
 * Change event record tracking modifications or lifecycle changes to endpoints.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@TableName("api_endpoint_change_events")
public class ApiEndpointChangeEvent implements Serializable {

	@TableId(type = IdType.ASSIGN_UUID)
	private String id;

	private String endpointId;
	private String discoveryRunId;
	private String changeType;
	private String previousValue;
	private String newValue;
	private String description;
	private LocalDateTime createdAt;

	@TableField(fill = FieldFill.INSERT)
	private LocalDateTime createTime;

	@TableLogic
	@TableField(fill = FieldFill.INSERT)
	private Integer deleted;
}
