package com.peggy.business.notification.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.peggy.business.notification.entity.UserDeviceToken;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;

import java.util.List;

@Mapper
public interface UserDeviceTokenMapper extends BaseMapper<UserDeviceToken> {

	@Select("SELECT * FROM user_device_tokens WHERE user_id = #{userId} AND deleted = 0")
	List<UserDeviceToken> selectActiveByUserId(@Param("userId") Long userId);
}
