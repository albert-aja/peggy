package com.peggy.business.aquascape.service;

import com.peggy.business.aquascape.entity.AquascapeCreature;
import com.peggy.business.aquascape.entity.AquascapeTank;

import java.util.List;

public interface AquascapeService {
	AquascapeTank getOrCreateTank(Long userId);
	List<AquascapeCreature> listCreatures(Long tankId);
	AquascapeTank feedTank(Long userId);
	AquascapeCreature addCreature(Long tankId, AquascapeCreature creature);
}
