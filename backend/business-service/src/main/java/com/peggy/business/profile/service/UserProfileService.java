package com.peggy.business.profile.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.business.profile.entity.UserProfile;

public interface UserProfileService extends IService<UserProfile> {

	UserProfile getByUserId(Long userId);

	UserProfile upsert(Long userId, UserProfile profile);
}
