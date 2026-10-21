package com.peggy.base.masterdata.entity;

import com.baomidou.mybatisplus.annotation.FieldFill;
import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableField;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableLogic;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.io.Serializable;
import java.time.LocalDateTime;

/**
 * Preserves the incomplete pocket creation intent while its requested institution
 * is awaiting admin review and master data creation.
 */
@Data
@TableName("pending_pocket_intents")
public class PendingPocketIntent implements Serializable {

	@TableId(type = IdType.ASSIGN_UUID)
	private String id;

	private String requestId;
	private String requesterId;
	private String pocketPayload; // Serialized JSON of pocket form fields
	private String status;        // 'WAITING', 'PROCESSING', 'COMPLETED', 'FAILED', 'CANCELLED'
	private String createdPocketId;
	private String idempotencyKey;
	private String errorMessage;
	private Integer retryCount;

	@TableField(fill = FieldFill.INSERT)
	private LocalDateTime createTime;

	@TableField(fill = FieldFill.INSERT_UPDATE)
	private LocalDateTime updateTime;

	@TableLogic
	@TableField(fill = FieldFill.INSERT)
	private Integer deleted;
}
