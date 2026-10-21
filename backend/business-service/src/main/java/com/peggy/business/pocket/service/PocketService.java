package com.peggy.business.pocket.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.business.pocket.dto.PocketDTO;
import com.peggy.business.pocket.entity.Pocket;

import java.util.List;

/**
 * Service contract for {@code Pocket}.
 */
public interface PocketService extends IService<Pocket> {

	List<Pocket> listByUserId(Long userId);

	void adjustBalance(Long pocketId, java.math.BigDecimal delta);

	PocketDTO createPocketWithInvitees(Long userId, PocketDTO dto);
}
