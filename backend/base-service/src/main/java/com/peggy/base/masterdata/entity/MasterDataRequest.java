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
 * Request ticket for adding a new financial institution or merchant master data.
 */
@Data
@TableName("master_data_requests")
public class MasterDataRequest implements Serializable {

	@TableId(type = IdType.ASSIGN_UUID)
	private String id;

	private String ticketCode;
	private String category; // 'INS' or 'MRC'
	private String scope;    // 'LOCAL' or 'GLB'
	private String countryCode;
	private Long countryId;
	private String requestedName;
	private String normalizedName;
	private String status;   // 'PENDING', 'PROCESSING', 'DONE', 'REJECTED'
	private String requesterId;
	private String reviewerId;
	private String reviewNotes;
	private String rejectionReason;
	private Long possibleDuplicateId;
	private String resultEntityType; // 'INS' or 'MRC'
	private String resultEntityId;
	private String payload;  // JSON string storing extra fields

	@TableField(fill = FieldFill.INSERT)
	private LocalDateTime createTime;

	@TableField(fill = FieldFill.INSERT_UPDATE)
	private LocalDateTime updateTime;

	@TableLogic
	@TableField(fill = FieldFill.INSERT)
	private Integer deleted;
}
