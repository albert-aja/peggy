package com.peggy.business.pocketcollab.approval.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

@Data
@EqualsAndHashCode(callSuper = true)
@TableName("pocket_approvals")
public class PocketApproval extends BaseEntity {
	private Long pocketId;
	private Long requesterId;
	private String actionType;
	private String status;
	private String payload;
}
