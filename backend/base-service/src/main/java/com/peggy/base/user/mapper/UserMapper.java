package com.peggy.base.user.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.peggy.base.user.entity.User;
import org.apache.ibatis.annotations.Mapper;

/**
 * MyBatis-Plus mapper for {@code User}.
 */
@Mapper
public interface UserMapper extends BaseMapper<User> {
}
