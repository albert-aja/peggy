package com.peggy.base.masterdata.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.base.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * Financial institution reference data (bank/e-wallet/cash/other).
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("institutions")
public class Institution extends BaseEntity {

	private String name;
	private String code;
	private String type;
	private Integer itemOrder;
	private String iconLogo;
}
