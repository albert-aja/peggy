package com.peggy.business.goal.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.business.goal.entity.Deposit;
import com.peggy.business.goal.mapper.DepositMapper;
import com.peggy.business.goal.service.DepositService;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
public class DepositServiceImpl extends ServiceImpl<DepositMapper, Deposit> implements DepositService {

	@Override
	public List<Deposit> listByUserId(Long userId) {
		return lambdaQuery().eq(Deposit::getUserId, userId).list();
	}
}
