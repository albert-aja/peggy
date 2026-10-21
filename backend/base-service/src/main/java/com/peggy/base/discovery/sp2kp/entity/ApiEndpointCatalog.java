package com.peggy.base.discovery.sp2kp.entity;

import com.baomidou.mybatisplus.annotation.*;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.io.Serializable;
import java.time.LocalDateTime;

/**
 * Deduplicated catalog of discovered API endpoints.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@TableName("api_endpoint_catalog")
public class ApiEndpointCatalog implements Serializable {

	@TableId(type = IdType.ASSIGN_UUID)
	private String id;

	private String host;
	private String path;
	private String httpMethod;
	private String discoverySource;
	private String verificationStatus;
	private String confidence;
	private LocalDateTime firstDiscoveredAt;
	private LocalDateTime lastObservedAt;
	private LocalDateTime lastVerifiedAt;
	private Integer lastHttpStatus;
	private String requestContentType;
	private String requestFields;
	private String queryParameters;
	private String responseContentType;
	private String responseSchemaSummary;
	private Integer consecutiveMissingCount;
	private String lifecycleStatus;
	private String notes;

	@TableField(fill = FieldFill.INSERT)
	private LocalDateTime createTime;

	@TableField(fill = FieldFill.INSERT_UPDATE)
	private LocalDateTime updateTime;

	@TableLogic
	@TableField(fill = FieldFill.INSERT)
	private Integer deleted;
}
