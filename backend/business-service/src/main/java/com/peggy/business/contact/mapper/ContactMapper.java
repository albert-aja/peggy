package com.peggy.business.contact.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.peggy.business.contact.entity.Contact;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;

import java.util.List;

@Mapper
public interface ContactMapper extends BaseMapper<Contact> {

	@Select("SELECT * FROM contacts WHERE id = #{id} AND deleted = 0 FOR UPDATE")
	Contact selectForUpdate(@Param("id") Long id);

	@Select("SELECT * FROM contacts WHERE user_id_1 = #{userId1} AND user_id_2 = #{userId2} AND deleted = 0")
	Contact findByCanonicalPair(@Param("userId1") Long userId1, @Param("userId2") Long userId2);

	@Select("<script>" +
			"SELECT * FROM contacts WHERE (user_id_1 = #{userId} OR user_id_2 = #{userId}) AND deleted = 0 " +
			"<if test='status != null'>AND status = #{status} </if>" +
			"ORDER BY update_time DESC" +
			"</script>")
	List<Contact> listByUserAndStatus(@Param("userId") Long userId, @Param("status") String status);
}
