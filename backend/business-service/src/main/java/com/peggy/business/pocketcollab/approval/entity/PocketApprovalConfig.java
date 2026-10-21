package com.peggy.business.pocketcollab.approval.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

@Data
@EqualsAndHashCode(callSuper = true)
@TableName("pocket_approval_configs")
public class PocketApprovalConfig extends BaseEntity {
	private Long pocketId;
	private String actionType;
	private Integer requiredApprovals;
}
