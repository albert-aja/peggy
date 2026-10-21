package com.peggy.base.discovery.sp2kp.entity;

import com.baomidou.mybatisplus.annotation.*;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.io.Serializable;
import java.time.LocalDateTime;

/**
 * Record of an API discovery crawler execution run.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@TableName("api_discovery_runs")
public class ApiDiscoveryRun implements Serializable {

	@TableId(type = IdType.ASSIGN_UUID)
	private String id;

	private LocalDateTime startedAt;
	private LocalDateTime completedAt;
	private String status;
	private Integer assetsScanned;
	private Integer candidatesFound;
	private Integer endpointsVerified;
	private Integer errorCount;
	private String summary;
	private String metadata;

	@TableField(fill = FieldFill.INSERT)
	private LocalDateTime createTime;

	@TableField(fill = FieldFill.INSERT_UPDATE)
	private LocalDateTime updateTime;

	@TableLogic
	@TableField(fill = FieldFill.INSERT)
	private Integer deleted;
}
