package com.peggy.business.contact.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.time.LocalDateTime;

/**
 * Structured member mention within a comment or reply.
 */
@Data
@TableName("comment_mentions")
public class CommentMention {

	@TableId(type = IdType.ASSIGN_ID)
	private Long id;

	private Long commentId;

	private Long pocketId;

	private Long mentionedUserId;

	private String mentionText;

	private Integer startIndex;

	private Integer endIndex;

	private LocalDateTime createTime;
}
