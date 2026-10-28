package com.peggy.base.modular.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.base.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * User module activation preference.
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("user_module_preferences")
public class UserModulePreference extends BaseEntity {

	private String userId;
	private String moduleKey;
	private Boolean enabled;
}
