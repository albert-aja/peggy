package com.peggy.business.profile.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.business.profile.entity.UserProfile;
import com.peggy.business.profile.mapper.UserProfileMapper;
import com.peggy.business.profile.service.UserProfileService;
import org.springframework.stereotype.Service;

@Service
public class UserProfileServiceImpl
		extends ServiceImpl<UserProfileMapper, UserProfile>
		implements UserProfileService {

	@Override
	public UserProfile getByUserId(Long userId) {
		return lambdaQuery().eq(UserProfile::getUserId, userId).one();
	}

	@Override
	public UserProfile upsert(Long userId, UserProfile profile) {
		UserProfile existing = getByUserId(userId);
		if (existing != null) {
			existing.setDisciplineScore(profile.getDisciplineScore());
			existing.setImpulsivenessScore(profile.getImpulsivenessScore());
			existing.setConsistencyScore(profile.getConsistencyScore());
			if (profile.getTimezone() != null && !profile.getTimezone().isBlank()) {
				existing.setTimezone(profile.getTimezone());
			}
			updateById(existing);
			return existing;
		} else {
			profile.setId(null);
			profile.setUserId(userId);
			if (profile.getTimezone() == null || profile.getTimezone().isBlank()) {
				profile.setTimezone("UTC");
			}
			save(profile);
			return profile;
		}
	}
}
