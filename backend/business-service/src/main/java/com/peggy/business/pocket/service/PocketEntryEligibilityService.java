package com.peggy.business.pocket.service;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.pocket.converter.PocketConverter;
import com.peggy.business.pocket.dto.PocketEntryEligibilityDTO;
import com.peggy.business.pocket.dto.PocketDTO;
import com.peggy.business.pocket.entity.Pocket;
import com.peggy.business.pocketcollab.entity.PocketRole;
import com.peggy.business.pocketcollab.entity.PocketUser;
import com.peggy.business.pocketcollab.mapper.PocketRoleMapper;
import com.peggy.business.pocketcollab.mapper.PocketUserMapper;
import com.peggy.business.pocketcollab.capability.entity.PocketUserDeniedCapability;
import com.peggy.business.pocketcollab.capability.mapper.PocketUserDeniedCapabilityMapper;
import com.peggy.business.pocketcollab.approval.entity.PocketApprovalConfig;
import com.peggy.business.pocketcollab.approval.mapper.PocketApprovalConfigMapper;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

import java.util.LinkedHashSet;
import java.util.List;
import java.util.Locale;
import java.util.Objects;
import java.util.Set;

@Service
@RequiredArgsConstructor
public class PocketEntryEligibilityService {
	public static final String WRITE = "transactions:write";
	private static final List<String> TYPES = List.of("income", "expense", "transfer");
	private final PocketService pocketService;
	private final PocketConverter converter;
	private final PocketUserMapper userMapper;
	private final PocketRoleMapper roleMapper;
	private final PocketUserDeniedCapabilityMapper deniedMapper;
	private final PocketApprovalConfigMapper approvalMapper;
	private final LiveRoleCapabilities capabilities;

	public PocketEntryEligibilityDTO evaluate(Long userId, Long pocketId, String type) {
		PocketEntryEligibilityDTO result = new PocketEntryEligibilityDTO();
		result.setReason("POCKET_UNAVAILABLE");
		if (userId == null || pocketId == null) return result;
		Pocket pocket = pocketService.getById(pocketId);
		if (pocket == null) return result;
		boolean owner = Objects.equals(userId, pocket.getUserId());
		List<PocketUser> memberships = userMapper.selectList(new LambdaQueryWrapper<PocketUser>()
				.eq(PocketUser::getPocketId, pocketId).eq(PocketUser::getUserId, userId));
		if (!owner && memberships.size() != 1) return result;
		boolean granted = owner;
		if (owner) {
			result.setRoleName("owner");
		} else {
			Long roleId = memberships.get(0).getRoleId();
			PocketRole role = roleId != null ? roleMapper.selectById(roleId) : null;
			if (role == null || !Objects.equals(role.getPocketId(), pocketId) || role.getTemplateId() == null) {
				result.setReason("ROLE_UNAVAILABLE");
				return result;
			}
			result.setRoleId(role.getId());
			result.setRoleName(role.getName());
			try {
				List<String> grants = capabilities.getGrantedCapabilities(role.getTemplateId());
				granted = grants != null && grants.contains(WRITE);
			} catch (RuntimeException unavailable) {
				result.setReason("CAPABILITIES_UNAVAILABLE");
				return result;
			}
		}
		boolean denied = deniedMapper.selectList(new LambdaQueryWrapper<PocketUserDeniedCapability>()
				.eq(PocketUserDeniedCapability::getPocketId, pocketId)
				.eq(PocketUserDeniedCapability::getUserId, userId)).stream()
				.map(PocketUserDeniedCapability::getCapability)
				.anyMatch(code -> WRITE.equals(code) || "transactions:*".equals(code) || "*".equals(code));
		result.setCapabilityGranted(granted && !denied);
		if (!granted || denied) {
			result.setReason(denied ? "CAPABILITY_DENIED" : "CAPABILITY_NOT_GRANTED");
			return result;
		}
		// Approval CRUD exists, but no approved financial-execution pipeline exists yet.
		boolean approvalRequired = approvalMapper.selectList(new LambdaQueryWrapper<PocketApprovalConfig>()
				.eq(PocketApprovalConfig::getPocketId, pocketId)).stream()
				.anyMatch(config -> config.getRequiredApprovals() == null || config.getRequiredApprovals() != 0);
		if (approvalRequired) {
			result.setReason("APPROVAL_REQUIRED");
			return result;
		}
		if (type == null || !TYPES.contains(type.toLowerCase(Locale.ROOT))) {
			result.setReason("UNSUPPORTED_TRANSACTION_TYPE");
			return result;
		}
		result.setEligible(true);
		result.setReason("ALLOWED");
		result.setAllowedTransactionTypes(TYPES);
		var dto = pocketData(pocket);
		if (!owner) dto.setShared(true);
		result.setPocket(dto);
		return result;
	}

	public PocketDTO pocketData(Pocket pocket) {
		PocketDTO dto = converter.toDto(pocket);
		long collaborators = userMapper.selectCount(new LambdaQueryWrapper<PocketUser>()
				.eq(PocketUser::getPocketId, pocket.getId()).ne(PocketUser::getUserId, pocket.getUserId()));
		dto.setShared(collaborators > 0);
		dto.setMemberCount((int) Math.max(1, collaborators + 1));
		return dto;
	}

	public List<PocketEntryEligibilityDTO> listEligible(Long userId, String type) {
		Set<Long> ids = new LinkedHashSet<>();
		pocketService.listByUserId(userId).forEach(p -> ids.add(p.getId()));
		userMapper.selectList(new LambdaQueryWrapper<PocketUser>().eq(PocketUser::getUserId, userId))
				.forEach(member -> ids.add(member.getPocketId()));
		return ids.stream().map(id -> evaluate(userId, id, type))
				.filter(PocketEntryEligibilityDTO::isEligible).toList();
	}

	public void requireEligible(Long userId, Long pocketId, String type) {
		if (pocketId == null) throw new BusinessException("POCKET_REQUIRED", "Pocket ID is required");
		PocketEntryEligibilityDTO decision = evaluate(userId, pocketId, type);
		if (!decision.isEligible()) {
			throw new BusinessException(decision.getReason(), "Pocket is not eligible for transaction entry");
		}
	}
}
