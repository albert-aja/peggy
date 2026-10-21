package com.peggy.business.pocketcollab.capability.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

@Data
@EqualsAndHashCode(callSuper = true)
@TableName("pocket_user_denied_capabilities")
public class PocketUserDeniedCapability extends BaseEntity {
	private Long pocketId;
	private Long userId;
	private String capability;
}
