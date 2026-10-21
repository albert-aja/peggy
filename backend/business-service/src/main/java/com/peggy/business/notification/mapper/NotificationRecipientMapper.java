package com.peggy.business.notification.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.peggy.business.notification.entity.NotificationRecipient;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;
import org.apache.ibatis.annotations.Update;

import java.time.LocalDateTime;
import java.util.List;

@Mapper
public interface NotificationRecipientMapper extends BaseMapper<NotificationRecipient> {

	@Select("SELECT COUNT(*) FROM notification_recipients WHERE recipient_user_id = #{userId} AND is_read = false AND deleted = 0")
	long countUnread(@Param("userId") Long userId);

	@Select("SELECT COUNT(*) FROM notification_recipients WHERE recipient_user_id = #{userId} AND is_seen = false AND deleted = 0")
	long countUnseen(@Param("userId") Long userId);

	@Update("UPDATE notification_recipients SET is_read = true, read_at = #{now}, update_time = #{now} " +
			"WHERE recipient_user_id = #{userId} AND is_read = false AND deleted = 0")
	int markAllAsRead(@Param("userId") Long userId, @Param("now") LocalDateTime now);

	@Update("UPDATE notification_recipients SET is_seen = true, seen_at = #{now}, update_time = #{now} " +
			"WHERE recipient_user_id = #{userId} AND is_seen = false AND deleted = 0")
	int markAllAsSeen(@Param("userId") Long userId, @Param("now") LocalDateTime now);

	@Update("<script>" +
			"UPDATE notification_recipients SET is_seen = true, seen_at = #{now}, update_time = #{now} " +
			"WHERE recipient_user_id = #{userId} AND deleted = 0 AND id IN " +
			"<foreach collection='ids' item='id' open='(' separator=',' close=')'>#{id}</foreach>" +
			"</script>")
	int markAsSeenBatch(@Param("userId") Long userId, @Param("ids") List<Long> ids, @Param("now") LocalDateTime now);
}
