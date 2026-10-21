package com.peggy.business.subpocket.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.business.subpocket.entity.Subpocket;

import java.util.List;

public interface SubpocketService extends IService<Subpocket> {

	List<Subpocket> listByPocketId(Long pocketId);
}
