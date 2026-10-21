package com.peggy.business.transaction.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.peggy.business.transaction.entity.Transaction;
import org.apache.ibatis.annotations.Mapper;

/**
 * MyBatis-Plus mapper for {@code Transaction}.
 */
@Mapper
public interface TransactionMapper extends BaseMapper<Transaction> {
}
