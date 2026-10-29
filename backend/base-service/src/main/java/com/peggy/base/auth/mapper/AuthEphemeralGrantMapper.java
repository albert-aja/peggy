package com.peggy.base.auth.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.peggy.base.auth.entity.AuthEphemeralGrant;
import org.apache.ibatis.annotations.Mapper;

@Mapper
public interface AuthEphemeralGrantMapper extends BaseMapper<AuthEphemeralGrant> {
}
