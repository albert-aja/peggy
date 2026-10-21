package com.peggy.business.contact.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.business.contact.dto.ContactDTO;
import com.peggy.business.contact.dto.ContactRequestInput;
import com.peggy.business.contact.entity.Contact;

import java.util.List;

public interface ContactService extends IService<Contact> {

	ContactDTO sendRequest(Long userId, ContactRequestInput input);

	ContactDTO acceptRequest(Long userId, Long contactId);

	void rejectRequest(Long userId, Long contactId);

	void cancelRequest(Long userId, Long contactId);

	List<ContactDTO> listContacts(Long userId, String status, String type);

	void removeContact(Long userId, Long contactId);

	void blockUser(Long userId, Long targetUserId);

	void unblockUser(Long userId, Long targetUserId);

	boolean areContacts(Long user1, Long user2);

	boolean isBlocked(Long user1, Long user2);
}
