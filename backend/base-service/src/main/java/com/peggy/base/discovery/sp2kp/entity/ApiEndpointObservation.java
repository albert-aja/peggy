package com.peggy.base.discovery.sp2kp.entity;

import com.baomidou.mybatisplus.annotation.*;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.io.Serializable;
import java.time.LocalDateTime;

/**
 * Historical observation or active verification test result for an endpoint.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@TableName("api_endpoint_observations")
public class ApiEndpointObservation implements Serializable {

	@TableId(type = IdType.ASSIGN_UUID)
	private String id;

	private String endpointId;
	private String discoveryRunId;
	private String observationType;
	private LocalDateTime observedAt;
	private Integer httpStatus;
	private String responseContentType;
	private Long responseSizeBytes;
	private String evidenceSummary;
	private String sanitizedError;
	private String metadata;

	@TableField(fill = FieldFill.INSERT)
	private LocalDateTime createTime;

	@TableField(fill = FieldFill.INSERT_UPDATE)
	private LocalDateTime updateTime;

	@TableLogic
	@TableField(fill = FieldFill.INSERT)
	private Integer deleted;
}
