package com.peggy.business.aquascape.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.peggy.business.aquascape.entity.AquascapeCreature;
import com.peggy.business.aquascape.entity.AquascapeTank;
import com.peggy.business.aquascape.mapper.AquascapeCreatureMapper;
import com.peggy.business.aquascape.mapper.AquascapeTankMapper;
import com.peggy.business.aquascape.service.AquascapeService;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
@RequiredArgsConstructor
public class AquascapeServiceImpl implements AquascapeService {

	private final AquascapeTankMapper tankMapper;
	private final AquascapeCreatureMapper creatureMapper;

	@Override
	public AquascapeTank getOrCreateTank(Long userId) {
		AquascapeTank tank = tankMapper.selectOne(
				new LambdaQueryWrapper<AquascapeTank>().eq(AquascapeTank::getUserId, userId)
		);
		if (tank == null) {
			tank = new AquascapeTank();
			tank.setUserId(userId);
			tank.setName("My Financial Coral Sanctuary");
			tank.setWaterQuality(95);
			tank.setEcoBalance(90);
			tank.setLevel(1);
			tankMapper.insert(tank);

			// Seed starter creature
			AquascapeCreature starter = new AquascapeCreature();
			starter.setTankId(tank.getId());
			starter.setSpecies("Clownfish");
			starter.setName("Nemo");
			starter.setRarity("COMMON");
			starter.setHealth(100);
			starter.setIsFlora(false);
			creatureMapper.insert(starter);
		}
		return tank;
	}

	@Override
	public List<AquascapeCreature> listCreatures(Long tankId) {
		return creatureMapper.selectList(
				new LambdaQueryWrapper<AquascapeCreature>().eq(AquascapeCreature::getTankId, tankId)
		);
	}

	@Override
	public AquascapeTank feedTank(Long userId) {
		AquascapeTank tank = getOrCreateTank(userId);
		tank.setWaterQuality(Math.min(100, tank.getWaterQuality() + 5));
		tank.setEcoBalance(Math.min(100, tank.getEcoBalance() + 3));
		tankMapper.updateById(tank);
		return tank;
	}

	@Override
	public AquascapeCreature addCreature(Long tankId, AquascapeCreature creature) {
		creature.setTankId(tankId);
		if (creature.getHealth() == null) creature.setHealth(100);
		if (creature.getRarity() == null) creature.setRarity("COMMON");
		if (creature.getIsFlora() == null) creature.setIsFlora(false);
		creatureMapper.insert(creature);
		return creature;
	}
}
