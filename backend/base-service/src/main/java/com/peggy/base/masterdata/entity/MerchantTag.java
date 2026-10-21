package com.peggy.base.masterdata.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.base.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * A single reusable, unique merchant tag (e.g. "subscription", "groceries").
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("merchant_tags")
public class MerchantTag extends BaseEntity {

	private String tag;
}
