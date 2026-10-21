package com.peggy.base.masterdata.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.base.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * Localized value for a single field of any translatable entity
 * (identified by {@code entityType} + {@code entityId} + {@code field}).
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("translations")
public class Translation extends BaseEntity {

	private String entityType;
	private Long entityId;
	private String field;
	private String languageCode;
	private String value;
}
