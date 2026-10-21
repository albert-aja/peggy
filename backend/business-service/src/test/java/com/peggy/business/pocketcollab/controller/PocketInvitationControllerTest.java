package com.peggy.business.pocketcollab.controller;

import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.pocket.service.PocketService;
import com.peggy.business.pocketcollab.converter.PocketInvitationConverter;
import com.peggy.business.pocketcollab.dto.PocketInvitationDTO;
import com.peggy.business.pocketcollab.entity.PocketInvitation;
import com.peggy.business.pocketcollab.service.PocketInvitationNotificationHelper;
import com.peggy.business.pocketcollab.service.PocketInvitationService;
import com.peggy.shared.dto.BaseResponse;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mapstruct.factory.Mappers;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.LocalDateTime;
import java.util.List;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class PocketInvitationControllerTest {

	@Mock
	private PocketInvitationService pocketInvitationService;

	@Mock
	private PocketService pocketService;

	@Mock
	private PocketInvitationNotificationHelper notificationHelper;

	private final PocketInvitationConverter converter = Mappers.getMapper(PocketInvitationConverter.class);
	private PocketInvitationController controller;

	@BeforeEach
	void setUp() {
		controller = new PocketInvitationController(
				pocketInvitationService,
				pocketService,
				converter,
				notificationHelper
		);
	}

	@Test
	@DisplayName("Accept endpoint delegates to service and returns DTO")
	void testAcceptEndpoint() {
		Long userId = 100L;
		Long invitationId = 1L;

		PocketInvitation accepted = new PocketInvitation();
		accepted.setId(invitationId);
		accepted.setInvitedUserId(userId);
		accepted.setStatus("accepted");
		accepted.setRespondedAt(LocalDateTime.now());

		when(pocketInvitationService.acceptInvitation(userId, invitationId)).thenReturn(accepted);

		BaseResponse<PocketInvitationDTO> response = controller.accept(userId, invitationId);

		assertTrue(response.isSuccess());
		assertNotNull(response.getData());
		assertEquals("accepted", response.getData().getStatus());
		assertEquals(invitationId, response.getData().getId());
	}

	@Test
	@DisplayName("Reject endpoint delegates to service and returns DTO")
	void testRejectEndpoint() {
		Long userId = 100L;
		Long invitationId = 2L;

		PocketInvitation rejected = new PocketInvitation();
		rejected.setId(invitationId);
		rejected.setInvitedUserId(userId);
		rejected.setStatus("rejected");
		rejected.setRespondedAt(LocalDateTime.now());

		when(pocketInvitationService.rejectInvitation(userId, invitationId)).thenReturn(rejected);

		BaseResponse<PocketInvitationDTO> response = controller.reject(userId, invitationId);

		assertTrue(response.isSuccess());
		assertEquals("rejected", response.getData().getStatus());
	}

	@Test
	@DisplayName("Cancel endpoint delegates to service and returns DTO")
	void testCancelEndpoint() {
		Long userId = 100L;
		Long invitationId = 3L;

		PocketInvitation cancelled = new PocketInvitation();
		cancelled.setId(invitationId);
		cancelled.setStatus("cancelled");
		cancelled.setRespondedAt(LocalDateTime.now());

		when(pocketInvitationService.cancelInvitation(userId, invitationId)).thenReturn(cancelled);

		BaseResponse<PocketInvitationDTO> response = controller.cancel(userId, invitationId);

		assertTrue(response.isSuccess());
		assertEquals("cancelled", response.getData().getStatus());
	}

	@Test
	@DisplayName("List received invitations returns DTO list")
	void testListReceived() {
		Long userId = 100L;
		PocketInvitation inv = new PocketInvitation();
		inv.setId(10L);
		inv.setInvitedUserId(userId);
		inv.setStatus("pending");

		when(pocketInvitationService.listByInvitedUserId(userId)).thenReturn(List.of(inv));

		BaseResponse<List<PocketInvitationDTO>> response = controller.listReceived(userId);

		assertTrue(response.isSuccess());
		assertEquals(1, response.getData().size());
		assertEquals(10L, response.getData().get(0).getId());
	}

	@Test
	@DisplayName("List sent invitations returns DTO list")
	void testListSent() {
		Long userId = 100L;
		PocketInvitation inv = new PocketInvitation();
		inv.setId(20L);
		inv.setInvitedBy(userId);
		inv.setStatus("pending");

		when(pocketInvitationService.listByInvitedBy(userId)).thenReturn(List.of(inv));

		BaseResponse<List<PocketInvitationDTO>> response = controller.listSent(userId);

		assertTrue(response.isSuccess());
		assertEquals(1, response.getData().size());
		assertEquals(20L, response.getData().get(0).getId());
	}

	@Test
	@DisplayName("List invitations by pocket delegates to service")
	void testListByPocket() {
		Long userId = 100L;
		Long pocketId = 55L;

		PocketInvitation inv = new PocketInvitation();
		inv.setId(30L);
		inv.setPocketId(pocketId);
		inv.setStatus("pending");

		when(pocketInvitationService.listByPocketId(userId, pocketId)).thenReturn(List.of(inv));

		BaseResponse<List<PocketInvitationDTO>> response = controller.listByPocket(userId, pocketId);

		assertTrue(response.isSuccess());
		assertEquals(1, response.getData().size());
		assertEquals(30L, response.getData().get(0).getId());
	}
}
