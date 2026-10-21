package com.peggy.business.notification.dto;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.List;

/**
 * Payload to mark notifications as seen.
 * If notificationIds is null or empty, marks all unseen notifications as seen.
 */
@Data
@NoArgsConstructor
@AllArgsConstructor
public class MarkSeenRequest {

	private List<Long> notificationIds;
}
