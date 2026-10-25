package com.peggy.business.dataquality.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.peggy.business.dataquality.entity.DataQualityIssue;
import org.apache.ibatis.annotations.Mapper;

@Mapper
public interface DataQualityIssueMapper extends BaseMapper<DataQualityIssue> {
}
