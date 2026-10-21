package com.peggy.business.aquascape.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

@Data
@EqualsAndHashCode(callSuper = true)
@TableName("aquascape_tanks")
public class AquascapeTank extends BaseEntity {
	private Long userId;
	private String name;
	private Integer waterQuality;
	private Integer ecoBalance;
	private Integer level;
}
