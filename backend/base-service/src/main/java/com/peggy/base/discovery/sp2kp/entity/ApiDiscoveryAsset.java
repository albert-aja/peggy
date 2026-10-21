package com.peggy.base.discovery.sp2kp.entity;

import com.baomidou.mybatisplus.annotation.*;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.io.Serializable;
import java.time.LocalDateTime;

/**
 * Record of a discovered frontend script/asset.
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@TableName("api_discovery_assets")
public class ApiDiscoveryAsset implements Serializable {

	@TableId(type = IdType.ASSIGN_UUID)
	private String id;

	private String assetUrl;
	private String contentHash;
	private LocalDateTime lastFetchedAt;
	private Integer httpStatus;
	private Long fileSizeBytes;
	private String scanStatus;
	private String errorMessage;

	@TableField(fill = FieldFill.INSERT)
	private LocalDateTime createTime;

	@TableField(fill = FieldFill.INSERT_UPDATE)
	private LocalDateTime updateTime;

	@TableLogic
	@TableField(fill = FieldFill.INSERT)
	private Integer deleted;
}
