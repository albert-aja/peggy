package com.peggy.business.transaction.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.peggy.business.transaction.entity.Tag;
import org.apache.ibatis.annotations.Mapper;

@Mapper
public interface TagMapper extends BaseMapper<Tag> {
}
