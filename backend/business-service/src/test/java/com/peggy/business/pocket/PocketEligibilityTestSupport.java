package com.peggy.business.pocket;

import com.peggy.business.pocket.converter.PocketConverter;
import com.peggy.business.pocket.service.LiveRoleCapabilities;
import com.peggy.business.pocket.service.PocketEntryEligibilityService;
import com.peggy.business.pocket.service.PocketService;
import com.peggy.business.pocketcollab.mapper.PocketUserMapper;
import com.peggy.business.pocketcollab.mapper.PocketRoleMapper;
import com.peggy.business.pocketcollab.capability.mapper.PocketUserDeniedCapabilityMapper;
import com.peggy.business.pocketcollab.approval.mapper.PocketApprovalConfigMapper;
import static org.mockito.Mockito.mock;

public final class PocketEligibilityTestSupport {
	private PocketEligibilityTestSupport() {}

	public static PocketEntryEligibilityService owners(PocketService pocketService) {
		return new PocketEntryEligibilityService(pocketService, PocketConverter.INSTANCE,
				mock(PocketUserMapper.class), mock(PocketRoleMapper.class),
				mock(PocketUserDeniedCapabilityMapper.class), mock(PocketApprovalConfigMapper.class),
				mock(LiveRoleCapabilities.class));
	}
}
