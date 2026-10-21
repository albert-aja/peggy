package com.peggy.business.pocketcollab.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.business.pocketcollab.entity.PocketRole;

import java.util.List;

public interface PocketRoleService extends IService<PocketRole> {

	List<PocketRole> listByPocketId(Long pocketId);
}
