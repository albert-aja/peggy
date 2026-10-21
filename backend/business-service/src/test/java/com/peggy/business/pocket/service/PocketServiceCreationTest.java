package com.peggy.business.pocket.service;

import com.peggy.business.client.base.UserClient;
import com.peggy.business.client.base.UserRpcClient;
import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.pocket.converter.PocketConverter;
import com.peggy.business.pocket.dto.InviteeInputDTO;
import com.peggy.business.pocket.dto.PocketDTO;
import com.peggy.business.pocket.entity.Pocket;
import com.peggy.business.pocket.mapper.PocketMapper;
import com.peggy.business.pocket.service.impl.PocketServiceImpl;
import com.peggy.business.pocketcollab.entity.PocketInvitation;
import com.peggy.business.pocketcollab.entity.PocketRole;
import com.peggy.business.pocketcollab.entity.PocketUser;
import com.peggy.business.pocketcollab.service.PocketInvitationNotificationHelper;
import com.peggy.business.pocketcollab.service.PocketInvitationService;
import com.peggy.business.pocketcollab.service.PocketRoleService;
import com.peggy.business.pocketcollab.service.PocketUserService;
import com.peggy.shared.dto.UserDto;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mapstruct.factory.Mappers;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.math.BigDecimal;
import java.util.Collections;
import java.util.List;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class PocketServiceCreationTest {

	@Mock
	private PocketMapper pocketMapper;

	@Mock
	private PocketUserService pocketUserService;

	@Mock
	private PocketRoleService pocketRoleService;

	@Mock
	private PocketInvitationService pocketInvitationService;

	@Mock
	private PocketInvitationNotificationHelper notificationHelper;

	@Mock
	private UserRpcClient userRpcClient;

	@Mock
	private UserClient userClient;

	private PocketServiceImpl pocketService;
	private final PocketConverter pocketConverter = Mappers.getMapper(PocketConverter.class);

	@BeforeEach
	void setUp() {
		pocketService = new PocketServiceImpl(
				pocketConverter,
				pocketUserService,
				pocketRoleService,
				pocketInvitationService,
				notificationHelper,
				userRpcClient,
				userClient
		);
		org.springframework.test.util.ReflectionTestUtils.setField(pocketService, "baseMapper", pocketMapper);
	}

	@Test
	@DisplayName("Create pocket without invitees successfully creates pocket and creator owner membership")
	void testCreatePocketWithoutInvitees() {
		Long userId = 100L;
		PocketDTO inputDto = new PocketDTO();
		inputDto.setName("Daily Expenses");
		inputDto.setType("asset");
		inputDto.setBalance(BigDecimal.valueOf(500));
		inputDto.setCurrency("USD");
		inputDto.setInvitees(null);

		when(pocketMapper.insert(any(Pocket.class))).thenAnswer(invocation -> {
			Pocket p = invocation.getArgument(0);
			p.setId(10L);
			return 1;
		});

		when(pocketRoleService.save(any(PocketRole.class))).thenAnswer(invocation -> {
			PocketRole r = invocation.getArgument(0);
			r.setId(1L);
			return true;
		});

		when(pocketUserService.save(any(PocketUser.class))).thenReturn(true);

		PocketDTO result = pocketService.createPocketWithInvitees(userId, inputDto);

		assertNotNull(result);
		assertEquals("Daily Expenses", result.getName());
		assertEquals(10L, result.getId());

		// Verify creator is assigned owner role
		ArgumentCaptor<PocketRole> roleCaptor = ArgumentCaptor.forClass(PocketRole.class);
		verify(pocketRoleService).save(roleCaptor.capture());
		assertEquals("owner", roleCaptor.getValue().getName());
		assertEquals(10L, roleCaptor.getValue().getPocketId());

		// Verify creator is assigned membership
		ArgumentCaptor<PocketUser> userCaptor = ArgumentCaptor.forClass(PocketUser.class);
		verify(pocketUserService).save(userCaptor.capture());
		assertEquals(userId, userCaptor.getValue().getUserId());
		assertEquals(10L, userCaptor.getValue().getPocketId());
		assertEquals(1L, userCaptor.getValue().getRoleId());

		// Verify no invitations were created
		verify(pocketInvitationService, never()).saveBatch(any());
		verify(notificationHelper, never()).notifyInvitationCreated(any(), any(), any(), any());
	}

	@Test
	@DisplayName("Create pocket with multiple valid invitees creates owner membership and batch inserts invitations")
	void testCreatePocketWithInviteesSuccess() {
		Long userId = 100L;
		PocketDTO inputDto = new PocketDTO();
		inputDto.setName("Trip to Japan");
		inputDto.setType("asset");
		inputDto.setCurrency("JPY");

		InviteeInputDTO invitee1 = new InviteeInputDTO(201L, "member", null);
		InviteeInputDTO invitee2 = new InviteeInputDTO(202L, "admin", null);
		inputDto.setInvitees(List.of(invitee1, invitee2));

		// Users 201 and 202 exist
		when(userRpcClient.getUserById(201L)).thenReturn(new UserDto(201L, "user1@example.com", false));
		when(userRpcClient.getUserById(202L)).thenReturn(new UserDto(202L, "user2@example.com", false));

		when(pocketMapper.insert(any(Pocket.class))).thenAnswer(invocation -> {
			Pocket p = invocation.getArgument(0);
			p.setId(20L);
			return 1;
		});

		when(pocketRoleService.save(any(PocketRole.class))).thenAnswer(invocation -> {
			PocketRole r = invocation.getArgument(0);
			r.setId(r.getName().hashCode() & 0x7fffffffL);
			return true;
		});

		when(pocketUserService.save(any(PocketUser.class))).thenReturn(true);
		when(pocketInvitationService.saveBatch(any())).thenReturn(true);

		PocketDTO result = pocketService.createPocketWithInvitees(userId, inputDto);

		assertNotNull(result);
		assertEquals(20L, result.getId());
		assertEquals(2, result.getInvitees().size());

		// Verify batch insert called with 2 invitations
		@SuppressWarnings("unchecked")
		ArgumentCaptor<List<PocketInvitation>> invCaptor = ArgumentCaptor.forClass(List.class);
		verify(pocketInvitationService).saveBatch(invCaptor.capture());
		List<PocketInvitation> savedInvitations = invCaptor.getValue();
		assertEquals(2, savedInvitations.size());

		assertEquals(201L, savedInvitations.get(0).getInvitedUserId());
		assertEquals("member", savedInvitations.get(0).getRole());
		assertEquals("pending", savedInvitations.get(0).getStatus());
		assertEquals(20L, savedInvitations.get(0).getPocketId());
		assertNotNull(savedInvitations.get(0).getExpiresAt());

		assertEquals(202L, savedInvitations.get(1).getInvitedUserId());
		assertEquals("admin", savedInvitations.get(1).getRole());
		assertEquals("pending", savedInvitations.get(1).getStatus());
		assertEquals(20L, savedInvitations.get(1).getPocketId());

		// Verify notifications were queued for invitees
		verify(notificationHelper).notifyInvitationCreated(eq(201L), eq("Trip to Japan"), eq(20L), any());
		verify(notificationHelper).notifyInvitationCreated(eq(202L), eq("Trip to Japan"), eq(20L), any());
	}

	@Test
	@DisplayName("Create pocket rejects self-invitation")
	void testCreatePocketRejectsSelfInvitation() {
		Long userId = 100L;
		PocketDTO inputDto = new PocketDTO();
		inputDto.setName("Secret Pocket");
		inputDto.setType("asset");

		InviteeInputDTO selfInvitee = new InviteeInputDTO(userId, "member", null);
		inputDto.setInvitees(List.of(selfInvitee));

		BusinessException ex = assertThrows(BusinessException.class, () ->
				pocketService.createPocketWithInvitees(userId, inputDto));
		assertEquals("CANNOT_INVITE_SELF", ex.getCode());

		verify(pocketMapper, never()).insert(any(Pocket.class));
		verify(pocketInvitationService, never()).saveBatch(any());
	}

	@Test
	@DisplayName("Create pocket rejects duplicate invitee user IDs in request")
	void testCreatePocketRejectsDuplicateInvitees() {
		Long userId = 100L;
		PocketDTO inputDto = new PocketDTO();
		inputDto.setName("Family Budget");
		inputDto.setType("asset");

		InviteeInputDTO inv1 = new InviteeInputDTO(201L, "member", null);
		InviteeInputDTO inv2 = new InviteeInputDTO(201L, "admin", null); // Duplicate ID 201
		inputDto.setInvitees(List.of(inv1, inv2));

		BusinessException ex = assertThrows(BusinessException.class, () ->
				pocketService.createPocketWithInvitees(userId, inputDto));
		assertEquals("DUPLICATE_INVITEE", ex.getCode());

		verify(pocketMapper, never()).insert(any(Pocket.class));
	}

	@Test
	@DisplayName("Create pocket rejects invitee with owner role")
	void testCreatePocketRejectsOwnerRole() {
		Long userId = 100L;
		PocketDTO inputDto = new PocketDTO();
		inputDto.setName("Project Alpha");
		inputDto.setType("asset");

		InviteeInputDTO inv = new InviteeInputDTO(201L, "owner", null);
		inputDto.setInvitees(List.of(inv));

		BusinessException ex = assertThrows(BusinessException.class, () ->
				pocketService.createPocketWithInvitees(userId, inputDto));
		assertEquals("INVALID_ROLE", ex.getCode());

		verify(pocketMapper, never()).insert(any(Pocket.class));
	}

	@Test
	@DisplayName("Create pocket rejects invitee with invalid unknown role")
	void testCreatePocketRejectsInvalidRole() {
		Long userId = 100L;
		PocketDTO inputDto = new PocketDTO();
		inputDto.setName("Project Alpha");
		inputDto.setType("asset");

		InviteeInputDTO inv = new InviteeInputDTO(201L, "god_mode", null);
		inputDto.setInvitees(List.of(inv));

		BusinessException ex = assertThrows(BusinessException.class, () ->
				pocketService.createPocketWithInvitees(userId, inputDto));
		assertEquals("INVALID_ROLE", ex.getCode());

		verify(pocketMapper, never()).insert(any(Pocket.class));
	}

	@Test
	@DisplayName("Create pocket rejects non-existent invitee user")
	void testCreatePocketRejectsNonExistentUser() {
		Long userId = 100L;
		PocketDTO inputDto = new PocketDTO();
		inputDto.setName("Project Alpha");
		inputDto.setType("asset");

		InviteeInputDTO inv = new InviteeInputDTO(9999L, "member", null);
		inputDto.setInvitees(List.of(inv));

		when(userRpcClient.getUserById(9999L)).thenReturn(null); // Not found

		BusinessException ex = assertThrows(BusinessException.class, () ->
				pocketService.createPocketWithInvitees(userId, inputDto));
		assertEquals("USER_NOT_FOUND", ex.getCode());

		verify(pocketMapper, never()).insert(any(Pocket.class));
	}

	@Test
	@DisplayName("Failure during batch insertion of invitations throws exception for transactional rollback")
	void testBatchInsertFailureThrowsExceptionAndRollsBack() {
		Long userId = 100L;
		PocketDTO inputDto = new PocketDTO();
		inputDto.setName("Project Alpha");
		inputDto.setType("asset");

		InviteeInputDTO inv = new InviteeInputDTO(201L, "member", null);
		inputDto.setInvitees(List.of(inv));

		when(userRpcClient.getUserById(201L)).thenReturn(new UserDto(201L, "user1@example.com", false));
		when(pocketMapper.insert(any(Pocket.class))).thenAnswer(invocation -> {
			Pocket p = invocation.getArgument(0);
			p.setId(99L);
			return 1;
		});
		when(pocketRoleService.save(any(PocketRole.class))).thenAnswer(invocation -> {
			PocketRole r = invocation.getArgument(0);
			r.setId(1L);
			return true;
		});
		when(pocketUserService.save(any(PocketUser.class))).thenReturn(true);

		// Batch insertion fails (e.g. database constraint or connection drop)
		when(pocketInvitationService.saveBatch(any())).thenThrow(new RuntimeException("Batch insert failed"));

		assertThrows(RuntimeException.class, () ->
				pocketService.createPocketWithInvitees(userId, inputDto));

		// Verify notifications were NOT dispatched
		verify(notificationHelper, never()).notifyInvitationCreated(any(), any(), any(), any());
	}
}
