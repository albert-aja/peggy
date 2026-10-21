package com.peggy.business.pocketcollab.approval.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

@Data
@EqualsAndHashCode(callSuper = true)
@TableName("pocket_approval_decisions")
public class PocketApprovalDecision extends BaseEntity {
	private Long approvalId;
	private Long approverId;
	private String decision;
	private String comment;
}
