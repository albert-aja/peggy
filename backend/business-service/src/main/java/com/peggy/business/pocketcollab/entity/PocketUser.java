package com.peggy.business.pocketcollab.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * Association of a user to a shared pocket with an assigned role.
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("pocket_users")
public class PocketUser extends BaseEntity {

	private Long userId;
	private Long pocketId;
	private Long roleId;
}
