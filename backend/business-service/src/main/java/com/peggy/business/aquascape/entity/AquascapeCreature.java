package com.peggy.business.aquascape.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

@Data
@EqualsAndHashCode(callSuper = true)
@TableName("aquascape_creatures")
public class AquascapeCreature extends BaseEntity {
	private Long tankId;
	private String species;
	private String name;
	private String rarity;
	private Integer health;
	private Boolean isFlora;
}
