package com.peggy.business.contact.entity;

import com.baomidou.mybatisplus.annotation.TableName;
import com.peggy.business.common.entity.BaseEntity;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * Represents a user-to-user contact relationship.
 * Pair is canonicalized: userId1 < userId2.
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("contacts")
public class Contact extends BaseEntity {

	private Long userId1;
	private Long userId2;
	private String status; // "pending", "accepted", "blocked"
	private Long requestedBy;
	private Long blockedBy;
}
