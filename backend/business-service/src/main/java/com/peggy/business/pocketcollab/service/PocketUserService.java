package com.peggy.business.pocketcollab.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.business.pocketcollab.entity.PocketUser;

import java.util.List;

public interface PocketUserService extends IService<PocketUser> {

	List<PocketUser> listByPocketId(Long pocketId);

	List<PocketUser> listByUserId(Long userId);
}
