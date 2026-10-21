package com.peggy.business.pocket.controller;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.peggy.business.client.base.UserClient;
import com.peggy.business.contact.entity.Activity;
import com.peggy.business.contact.mapper.ActivityMapper;
import com.peggy.business.pocket.dto.AdminPocketSummaryDTO;
import com.peggy.business.pocket.entity.Pocket;
import com.peggy.business.pocket.mapper.PocketMapper;
import com.peggy.business.pocket.service.PocketService;
import com.peggy.business.pocketcollab.entity.PocketUser;
import com.peggy.business.pocketcollab.mapper.PocketUserMapper;
import com.peggy.shared.dto.BaseResponse;
import com.peggy.shared.dto.UserDto;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.Collections;
import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class AdminPocketControllerTest {

	@Mock
	private PocketMapper pocketMapper;

	@Mock
	private PocketUserMapper pocketUserMapper;

	@Mock
	private ActivityMapper activityMapper;

	@Mock
	private PocketService pocketService;

	@Mock
	private UserClient userClient;

	private AdminPocketController controller;

	@BeforeEach
	void setUp() {
		controller = new AdminPocketController(
				pocketMapper,
				pocketUserMapper,
				activityMapper,
				pocketService,
				userClient
		);
	}

	@Test
	@DisplayName("listPockets returns aggregated summaries and counts")
	void testListPockets() {
		Pocket p = new Pocket();
		p.setId(10L);
		p.setUserId(101L);
		p.setName("Vacation Pocket");
		p.setType("SHARED");
		p.setBalance(new BigDecimal("1500000"));
		p.setCurrency("IDR");
		p.setCreateTime(LocalDateTime.now());

		Page<Pocket> pageResult = new Page<>(1, 10, 1);
		pageResult.setRecords(List.of(p));

		when(pocketMapper.selectPage(any(), any())).thenReturn(pageResult);
		when(pocketUserMapper.selectCount(any())).thenReturn(2L);
		when(activityMapper.selectCount(any())).thenReturn(5L);

		UserDto mockUser = new UserDto();
		mockUser.setId(101L);
		mockUser.setEmail("alice@peggy.app");
		when(userClient.getById(101L)).thenReturn(BaseResponse.ok(mockUser));

		BaseResponse<Map<String, Object>> response = controller.listPockets(1, 10, null, null);

		assertNotNull(response);
		assertTrue(response.isSuccess());
		Map<String, Object> data = response.getData();
		assertNotNull(data);

		@SuppressWarnings("unchecked")
		List<AdminPocketSummaryDTO> records = (List<AdminPocketSummaryDTO>) data.get("records");
		assertEquals(1, records.size());
		AdminPocketSummaryDTO item = records.get(0);
		assertEquals("Vacation Pocket", item.getName());
		assertEquals("alice@peggy.app", item.getOwnerEmail());
		assertEquals("alice", item.getOwnerName());
		assertEquals(3, item.getMemberCount()); // 2 collaborators + 1 owner
		assertEquals(5, item.getActivityCount());
		assertEquals("ACTIVE", item.getStatus());
	}

	@Test
	@DisplayName("updateStatus freezes pocket properly")
	void testUpdateStatus() {
		Pocket p = new Pocket();
		p.setId(22L);
		p.setName("Suspicious Pool");
		when(pocketMapper.selectById(22L)).thenReturn(p);

		BaseResponse<Map<String, Object>> response = controller.updateStatus(22L, "FROZEN");

		assertNotNull(response);
		assertTrue(response.isSuccess());
		assertEquals("FROZEN", response.getData().get("status"));
	}

	@Test
	@DisplayName("deleteActivity moderates and removes target activity")
	void testDeleteActivity() {
		Activity act = new Activity();
		act.setId(99L);
		when(activityMapper.selectById(99L)).thenReturn(act);

		BaseResponse<Void> res = controller.deleteActivity(99L);

		assertNotNull(res);
		assertTrue(res.isSuccess());
		verify(activityMapper, times(1)).deleteById(99L);
	}
}
