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
 * Immutable revision of a merchant, category or institution definition.
 * {@code snapshot} holds the business fields (JSON) as they were after the change.
 */
@Data
@TableName("master_data_revisions")
public class MasterDataRevision implements Serializable {

	@TableId(type = IdType.ASSIGN_UUID)
	private String id;

	private String entityType;   // MERCHANT, CATEGORY, INSTITUTION
	private Long entityId;
	private Integer revisionNo;
	private String action;       // BASELINE, CREATE, UPDATE, DELETE, ROLLBACK
	private String snapshot;     // JSON
	private String changedFields; // JSON array
	private String actorId;
	private String reason;
	private Integer rolledBackFromRevision;

	@TableField(fill = FieldFill.INSERT)
	private LocalDateTime createTime;

	@TableField(fill = FieldFill.INSERT_UPDATE)
	private LocalDateTime updateTime;

	@TableLogic
	@TableField(fill = FieldFill.INSERT)
	private Integer deleted;
}
