package com.peggy.business.contact.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.peggy.business.contact.entity.Comment;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;

import java.util.List;

@Mapper
public interface CommentMapper extends BaseMapper<Comment> {

	@Select("SELECT * FROM comments WHERE target_type = #{targetType} AND target_id = #{targetId} ORDER BY COALESCE(create_time, created_at) ASC")
	List<Comment> selectAllByTarget(@Param("targetType") String targetType, @Param("targetId") Long targetId);

	@Select("SELECT * FROM comments WHERE id = #{id}")
	Comment selectRawById(@Param("id") Long id);
}

