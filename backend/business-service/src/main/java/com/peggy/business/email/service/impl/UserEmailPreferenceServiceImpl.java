package com.peggy.business.email.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.peggy.business.client.base.UserRpcClient;
import com.peggy.business.email.dto.UserEmailPreferenceDTO;
import com.peggy.business.email.entity.UserEmailPreference;
import com.peggy.business.email.mapper.UserEmailPreferenceMapper;
import com.peggy.business.email.service.UserEmailPreferenceService;
import com.peggy.shared.dto.UserDto;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.List;

@Slf4j
@Service
@RequiredArgsConstructor
public class UserEmailPreferenceServiceImpl implements UserEmailPreferenceService {

	private final UserEmailPreferenceMapper preferenceMapper;

	@Autowired(required = false)
	private UserRpcClient userRpcClient;

	@Override
	public UserEmailPreferenceDTO getPreferenceByUserId(Long userId) {
		UserEmailPreference pref = preferenceMapper.selectOne(
				new LambdaQueryWrapper<UserEmailPreference>()
						.eq(UserEmailPreference::getUserId, userId)
						.eq(UserEmailPreference::getDeleted, 0)
						.last("LIMIT 1"));

		if (pref == null) {
			String defaultEmail = resolveUserEmail(userId);
			pref = UserEmailPreference.builder()
					.userId(userId)
					.email(defaultEmail)
					.monthlyDigestEnabled(true)
					.budgetAlertsEnabled(true)
					.billRemindersEnabled(true)
					.preferredCurrency("IDR")
					.build();
			pref.setCreateTime(LocalDateTime.now());
			pref.setUpdateTime(LocalDateTime.now());
			pref.setDeleted(0);
			preferenceMapper.insert(pref);
		}

		return toDto(pref);
	}

	@Override
	@Transactional
	public UserEmailPreferenceDTO updatePreference(Long userId, UserEmailPreferenceDTO dto) {
		UserEmailPreference pref = preferenceMapper.selectOne(
				new LambdaQueryWrapper<UserEmailPreference>()
						.eq(UserEmailPreference::getUserId, userId)
						.eq(UserEmailPreference::getDeleted, 0)
						.last("LIMIT 1"));

		if (pref == null) {
			pref = new UserEmailPreference();
			pref.setUserId(userId);
			pref.setCreateTime(LocalDateTime.now());
			pref.setDeleted(0);
		}

		if (dto.getEmail() != null && !dto.getEmail().isBlank()) {
			pref.setEmail(dto.getEmail().trim());
		} else if (pref.getEmail() == null) {
			pref.setEmail(resolveUserEmail(userId));
		}

		if (dto.getMonthlyDigestEnabled() != null) {
			pref.setMonthlyDigestEnabled(dto.getMonthlyDigestEnabled());
		}
		if (dto.getBudgetAlertsEnabled() != null) {
			pref.setBudgetAlertsEnabled(dto.getBudgetAlertsEnabled());
		}
		if (dto.getBillRemindersEnabled() != null) {
			pref.setBillRemindersEnabled(dto.getBillRemindersEnabled());
		}
		if (dto.getPreferredCurrency() != null && !dto.getPreferredCurrency().isBlank()) {
			pref.setPreferredCurrency(dto.getPreferredCurrency().trim().toUpperCase());
		}

		pref.setUpdateTime(LocalDateTime.now());

		if (pref.getId() == null) {
			preferenceMapper.insert(pref);
		} else {
			preferenceMapper.updateById(pref);
		}

		return toDto(pref);
	}

	@Override
	public List<UserEmailPreference> getAllActiveDigestSubscribers() {
		return preferenceMapper.selectList(
				new LambdaQueryWrapper<UserEmailPreference>()
						.eq(UserEmailPreference::getMonthlyDigestEnabled, true)
						.eq(UserEmailPreference::getDeleted, 0));
	}

	@Override
	public void markDigestSent(Long userId, LocalDateTime timestamp) {
		UserEmailPreference pref = preferenceMapper.selectOne(
				new LambdaQueryWrapper<UserEmailPreference>()
						.eq(UserEmailPreference::getUserId, userId)
						.eq(UserEmailPreference::getDeleted, 0)
						.last("LIMIT 1"));

		if (pref != null) {
			pref.setLastDigestSentAt(timestamp != null ? timestamp : LocalDateTime.now());
			pref.setUpdateTime(LocalDateTime.now());
			preferenceMapper.updateById(pref);
		}
	}

	private String resolveUserEmail(Long userId) {
		if (userRpcClient != null) {
			try {
				UserDto user = userRpcClient.getUserById(userId);
				if (user != null && user.getEmail() != null && !user.getEmail().isBlank()) {
					return user.getEmail();
				}
			} catch (Exception e) {
				log.debug("Could not resolve email from UserRpcClient for user {}: {}", userId, e.getMessage());
			}
		}
		return "user" + userId + "@peggy.app";
	}

	private UserEmailPreferenceDTO toDto(UserEmailPreference entity) {
		return UserEmailPreferenceDTO.builder()
				.userId(entity.getUserId())
				.email(entity.getEmail())
				.monthlyDigestEnabled(entity.getMonthlyDigestEnabled())
				.budgetAlertsEnabled(entity.getBudgetAlertsEnabled())
				.billRemindersEnabled(entity.getBillRemindersEnabled())
				.preferredCurrency(entity.getPreferredCurrency())
				.lastDigestSentAt(entity.getLastDigestSentAt())
				.build();
	}
}
