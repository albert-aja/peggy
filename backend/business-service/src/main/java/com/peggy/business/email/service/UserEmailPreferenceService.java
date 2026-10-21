package com.peggy.business.email.service;

import com.peggy.business.email.dto.UserEmailPreferenceDTO;
import com.peggy.business.email.entity.UserEmailPreference;

import java.time.LocalDateTime;
import java.util.List;

public interface UserEmailPreferenceService {

	UserEmailPreferenceDTO getPreferenceByUserId(Long userId);

	UserEmailPreferenceDTO updatePreference(Long userId, UserEmailPreferenceDTO dto);

	List<UserEmailPreference> getAllActiveDigestSubscribers();

	void markDigestSent(Long userId, LocalDateTime timestamp);
}
