package com.peggy.business.contact.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.peggy.business.contact.entity.RecentInteraction;
import org.apache.ibatis.annotations.Insert;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;

import java.time.LocalDateTime;
import java.util.List;

@Mapper
public interface RecentInteractionMapper extends BaseMapper<RecentInteraction> {

	@Insert("INSERT INTO recent_interactions (user_id, other_user_id, last_interacted_at, interaction_count, score, create_time, update_time) " +
			"VALUES (#{userId}, #{otherUserId}, #{now}, 1, #{weight}, #{now}, #{now}) " +
			"ON CONFLICT (user_id, other_user_id) DO UPDATE SET " +
			"interaction_count = recent_interactions.interaction_count + 1, " +
			"score = recent_interactions.score + EXCLUDED.score, " +
			"last_interacted_at = EXCLUDED.last_interacted_at, " +
			"update_time = EXCLUDED.update_time")
	int upsertInteraction(
			@Param("userId") Long userId,
			@Param("otherUserId") Long otherUserId,
			@Param("weight") Double weight,
			@Param("now") LocalDateTime now);

	@Select("SELECT * FROM recent_interactions WHERE user_id = #{userId} ORDER BY last_interacted_at DESC LIMIT #{limit}")
	List<RecentInteraction> listByUserOrderByLastInteracted(
			@Param("userId") Long userId,
			@Param("limit") int limit);

	@Select("SELECT * FROM recent_interactions WHERE user_id = #{userId} AND other_user_id = #{otherUserId}")
	RecentInteraction findPair(
			@Param("userId") Long userId,
			@Param("otherUserId") Long otherUserId);
}
