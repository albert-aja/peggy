package com.peggy.base.masterdata.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.base.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * Join entity linking a {@code Merchant} to a {@code MerchantTag}.
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("merchant_tag_relations")
public class MerchantTagRelation extends BaseEntity {

	private Long merchantId;
	private Long tagId;
}
