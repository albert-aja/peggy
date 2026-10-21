package com.peggy.business.profile.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.peggy.business.profile.entity.UserProfile;
import org.apache.ibatis.annotations.Mapper;

@Mapper
public interface UserProfileMapper extends BaseMapper<UserProfile> {
}
