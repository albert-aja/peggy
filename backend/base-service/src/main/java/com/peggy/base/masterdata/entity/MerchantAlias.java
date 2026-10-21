package com.peggy.base.masterdata.entity;

import com.baomidou.mybatisplus.annotation.FieldFill;
import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableField;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableLogic;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.io.Serializable;
import java.time.LocalDateTime;

/**
 * Alternative name or spelling mapped to a verified merchant entity.
 */
@Data
@TableName("merchant_aliases")
public class MerchantAlias implements Serializable {

	@TableId(type = IdType.ASSIGN_UUID)
	private String id;

	private Long merchantId;
	private String alias;
	private String normalizedAlias;

	@TableField(fill = FieldFill.INSERT)
	private LocalDateTime createTime;

	@TableLogic
	@TableField(fill = FieldFill.INSERT)
	private Integer deleted;
}
