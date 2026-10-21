package com.peggy.business.goal.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.business.goal.entity.Deposit;

import java.util.List;

public interface DepositService extends IService<Deposit> {

	List<Deposit> listByUserId(Long userId);
}
