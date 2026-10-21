package com.peggy.business.contact;

import com.baomidou.mybatisplus.core.MybatisConfiguration;
import com.baomidou.mybatisplus.core.metadata.TableInfoHelper;
import com.peggy.business.client.base.UserClient;
import com.peggy.business.common.exception.BusinessException;
import com.peggy.business.contact.dto.ContactDTO;
import com.peggy.business.contact.dto.ContactRequestInput;
import com.peggy.business.contact.dto.InteractionEventType;
import com.peggy.business.contact.entity.Contact;
import com.peggy.business.contact.mapper.ContactMapper;
import com.peggy.business.contact.service.RecentInteractionService;
import com.peggy.business.contact.service.impl.ContactServiceImpl;
import com.peggy.business.notification.service.NotificationService;
import org.apache.ibatis.builder.MapperBuilderAssistant;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.List;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class ContactServiceTest {

	@Mock
	private ContactMapper contactMapper;

	@Mock
	private RecentInteractionService recentInteractionService;

	@Mock
	private NotificationService notificationService;

	@Mock
	private UserClient userClient;

	@InjectMocks
	private ContactServiceImpl contactService;

	@BeforeEach
	void setUp() {
		// Initialize MyBatis-Plus TableInfo cache for Contact entity
		MapperBuilderAssistant assistant = new MapperBuilderAssistant(new MybatisConfiguration(), "");
		TableInfoHelper.initTableInfo(assistant, Contact.class);
		org.springframework.test.util.ReflectionTestUtils.setField(contactService, "baseMapper", contactMapper);
	}

	@Test
	@DisplayName("Sending contact request canonicalizes pair (userId1 < userId2) and sets status pending")
	void testSendContactRequestCanonicalPair() {
		Long callerId = 300L;
		Long targetId = 100L;

		when(contactMapper.findByCanonicalPair(100L, 300L)).thenReturn(null);
		when(contactMapper.insert(any(Contact.class))).thenAnswer(inv -> {
			Contact c = inv.getArgument(0);
			c.setId(1L);
			return 1;
		});

		ContactRequestInput input = ContactRequestInput.builder().targetUserId(targetId).build();
		ContactDTO dto = contactService.sendRequest(callerId, input);

		assertNotNull(dto);
		assertEquals(100L, dto.getContactUserId());
		assertEquals("pending", dto.getStatus());
		assertEquals(callerId, dto.getRequestedBy());
		assertTrue(dto.getIsRequester());

		ArgumentCaptor<Contact> captor = ArgumentCaptor.forClass(Contact.class);
		verify(contactMapper).insert(captor.capture());
		Contact saved = captor.getValue();
		assertEquals(100L, saved.getUserId1());
		assertEquals(300L, saved.getUserId2());
		assertEquals(callerId, saved.getRequestedBy());

		verify(recentInteractionService).recordInteraction(callerId, targetId, InteractionEventType.CONTACT_REQUEST_SENT);
	}

	@Test
	@DisplayName("Sending contact request to self is rejected with CANNOT_CONTACT_SELF")
	void testSendContactRequestSelfFails() {
		ContactRequestInput input = ContactRequestInput.builder().targetUserId(100L).build();
		BusinessException ex = assertThrows(BusinessException.class, () ->
				contactService.sendRequest(100L, input)
		);
		assertEquals("CANNOT_CONTACT_SELF", ex.getCode());
	}

	@Test
	@DisplayName("Duplicate contact request in the same direction returns existing pending request idempotently")
	void testDuplicateRequestSameDirectionIdempotent() {
		Long callerId = 100L;
		Long targetId = 200L;

		Contact existing = new Contact();
		existing.setId(10L);
		existing.setUserId1(100L);
		existing.setUserId2(200L);
		existing.setStatus("pending");
		existing.setRequestedBy(callerId);

		when(contactMapper.findByCanonicalPair(100L, 200L)).thenReturn(existing);

		ContactRequestInput input = ContactRequestInput.builder().targetUserId(targetId).build();
		ContactDTO dto = contactService.sendRequest(callerId, input);

		assertEquals(10L, dto.getId());
		assertEquals("pending", dto.getStatus());
		verify(contactMapper, never()).insert(any(Contact.class));
	}

	@Test
	@DisplayName("Mutual pending contact request in opposite direction automatically accepts relationship")
	void testMutualRequestOppositeDirectionAutoAccepts() {
		Long callerId = 200L;
		Long targetId = 100L;

		Contact existing = new Contact();
		existing.setId(20L);
		existing.setUserId1(100L);
		existing.setUserId2(200L);
		existing.setStatus("pending");
		existing.setRequestedBy(100L); // previously requested by target

		when(contactMapper.findByCanonicalPair(100L, 200L)).thenReturn(existing);
		when(contactMapper.updateById(any(Contact.class))).thenReturn(1);

		ContactRequestInput input = ContactRequestInput.builder().targetUserId(targetId).build();
		ContactDTO dto = contactService.sendRequest(callerId, input);

		assertEquals("accepted", dto.getStatus());
		verify(contactMapper).updateById(existing);
		verify(recentInteractionService).recordInteraction(callerId, targetId, InteractionEventType.CONTACT_REQUEST_ACCEPTED);
	}

	@Test
	@DisplayName("Recipient can accept incoming contact request")
	void testAcceptRequestSuccess() {
		Long recipientId = 200L;
		Long requesterId = 100L;

		Contact contact = new Contact();
		contact.setId(5L);
		contact.setUserId1(100L);
		contact.setUserId2(200L);
		contact.setStatus("pending");
		contact.setRequestedBy(requesterId);

		when(contactMapper.selectById(5L)).thenReturn(contact);
		when(contactMapper.updateById(any(Contact.class))).thenReturn(1);

		ContactDTO accepted = contactService.acceptRequest(recipientId, 5L);

		assertEquals("accepted", accepted.getStatus());
		verify(recentInteractionService).recordInteraction(recipientId, requesterId, InteractionEventType.CONTACT_REQUEST_ACCEPTED);
	}

	@Test
	@DisplayName("Requester cannot accept their own contact request")
	void testAcceptOwnRequestDenied() {
		Long requesterId = 100L;

		Contact contact = new Contact();
		contact.setId(5L);
		contact.setUserId1(100L);
		contact.setUserId2(200L);
		contact.setStatus("pending");
		contact.setRequestedBy(requesterId);

		when(contactMapper.selectById(5L)).thenReturn(contact);

		BusinessException ex = assertThrows(BusinessException.class, () ->
				contactService.acceptRequest(requesterId, 5L)
		);
		assertEquals("ACCESS_DENIED", ex.getCode());
	}

	@Test
	@DisplayName("Recipient can reject incoming contact request")
	void testRejectRequestSuccess() {
		Long recipientId = 200L;

		Contact contact = new Contact();
		contact.setId(7L);
		contact.setUserId1(100L);
		contact.setUserId2(200L);
		contact.setStatus("pending");
		contact.setRequestedBy(100L);

		when(contactMapper.selectById(7L)).thenReturn(contact);
		when(contactMapper.deleteById(7L)).thenReturn(1);

		assertDoesNotThrow(() -> contactService.rejectRequest(recipientId, 7L));
		verify(contactMapper).deleteById(7L);
	}

	@Test
	@DisplayName("Requester cannot reject incoming contact request")
	void testRejectRequestByRequesterDenied() {
		Long requesterId = 100L;

		Contact contact = new Contact();
		contact.setId(7L);
		contact.setUserId1(100L);
		contact.setUserId2(200L);
		contact.setStatus("pending");
		contact.setRequestedBy(requesterId);

		when(contactMapper.selectById(7L)).thenReturn(contact);

		BusinessException ex = assertThrows(BusinessException.class, () ->
				contactService.rejectRequest(requesterId, 7L)
		);
		assertEquals("ACCESS_DENIED", ex.getCode());
	}

	@Test
	@DisplayName("Requester can cancel outgoing contact request")
	void testCancelRequestSuccess() {
		Long requesterId = 100L;

		Contact contact = new Contact();
		contact.setId(8L);
		contact.setUserId1(100L);
		contact.setUserId2(200L);
		contact.setStatus("pending");
		contact.setRequestedBy(requesterId);

		when(contactMapper.selectById(8L)).thenReturn(contact);
		when(contactMapper.deleteById(8L)).thenReturn(1);

		assertDoesNotThrow(() -> contactService.cancelRequest(requesterId, 8L));
		verify(contactMapper).deleteById(8L);
	}

	@Test
	@DisplayName("Recipient cannot cancel outgoing request")
	void testCancelRequestByRecipientDenied() {
		Long recipientId = 200L;

		Contact contact = new Contact();
		contact.setId(8L);
		contact.setUserId1(100L);
		contact.setUserId2(200L);
		contact.setStatus("pending");
		contact.setRequestedBy(100L);

		when(contactMapper.selectById(8L)).thenReturn(contact);

		BusinessException ex = assertThrows(BusinessException.class, () ->
				contactService.cancelRequest(recipientId, 8L)
		);
		assertEquals("ACCESS_DENIED", ex.getCode());
	}

	@Test
	@DisplayName("Directional blocking allows only the blocker to unblock")
	void testDirectionalBlockingAndUnblocking() {
		Long blockerId = 100L;
		Long blockedUserId = 200L;

		// 1. Blocker blocks user
		when(contactMapper.findByCanonicalPair(100L, 200L)).thenReturn(null);
		when(contactMapper.insert(any(Contact.class))).thenReturn(1);

		contactService.blockUser(blockerId, blockedUserId);

		ArgumentCaptor<Contact> captor = ArgumentCaptor.forClass(Contact.class);
		verify(contactMapper).insert(captor.capture());
		Contact savedBlock = captor.getValue();
		assertEquals("blocked", savedBlock.getStatus());
		assertEquals(blockerId, savedBlock.getBlockedBy());

		// 2. Blocked user attempting to unblock is denied
		savedBlock.setId(50L);
		when(contactMapper.findByCanonicalPair(100L, 200L)).thenReturn(savedBlock);

		BusinessException ex = assertThrows(BusinessException.class, () ->
				contactService.unblockUser(blockedUserId, blockerId)
		);
		assertEquals("ACCESS_DENIED", ex.getCode());

		// 3. Blocker unblocks successfully
		when(contactMapper.deleteById(50L)).thenReturn(1);
		assertDoesNotThrow(() -> contactService.unblockUser(blockerId, blockedUserId));
		verify(contactMapper).deleteById(50L);
	}
}
