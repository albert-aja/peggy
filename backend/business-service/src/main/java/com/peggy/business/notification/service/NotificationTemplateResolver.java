package com.peggy.business.notification.service;

import org.springframework.stereotype.Component;

import java.util.HashMap;
import java.util.Map;

/**
 * Resolves localized notification template text and formats dynamic parameters.
 */
@Component
public class NotificationTemplateResolver {

	public record RenderedContent(String title, String body) {}

	private static final Map<String, RenderedContent> TEMPLATES = new HashMap<>();

	static {
		TEMPLATES.put("pocket.invitation_received", new RenderedContent(
				"Pocket Invitation",
				"You have been invited to join the shared pocket '${pocketName}'."
		));
		TEMPLATES.put("pocket.invitation_accepted", new RenderedContent(
				"Invitation Accepted",
				"User ${memberUserId} accepted your invitation to join pocket '${pocketName}'."
		));
		TEMPLATES.put("pocket.invitation_rejected", new RenderedContent(
				"Invitation Declined",
				"User ${memberUserId} declined your invitation to join pocket '${pocketName}'."
		));
		TEMPLATES.put("contact.request_received", new RenderedContent(
				"New Contact Request",
				"User ${actorId} sent you a contact request."
		));
		TEMPLATES.put("contact.request_accepted", new RenderedContent(
				"Contact Request Accepted",
				"User ${actorId} accepted your contact request."
		));
		TEMPLATES.put("transaction.created", new RenderedContent(
				"New Transaction",
				"A transaction '${description}' of ${amount} was recorded in pocket '${pocketName}'."
		));
		TEMPLATES.put("pocket.member_mentioned", new RenderedContent(
				"Mentioned in ${pocketName}",
				"${actorName} mentioned you: \"${commentSnippet}\""
		));
		TEMPLATES.put("pocket.comment_reply", new RenderedContent(
				"New reply in ${pocketName}",
				"${actorName} replied: \"${commentSnippet}\""
		));
		TEMPLATES.put("transaction.new_comment", new RenderedContent(
				"Comment on transaction",
				"${actorName} commented on \"${txTitle}\": \"${commentSnippet}\""
		));
		TEMPLATES.put("transaction.reaction", new RenderedContent(
				"Reaction on transaction",
				"${actorName} reacted ${reactionType} to \"${txTitle}\""
		));
	}

	public RenderedContent resolve(String templateKey, Map<String, Object> params, String defaultTitle, String defaultBody) {
		RenderedContent tmpl = TEMPLATES.get(templateKey);
		String titleTemplate = (tmpl != null) ? tmpl.title() : (defaultTitle != null ? defaultTitle : "Notification");
		String bodyTemplate = (tmpl != null) ? tmpl.body() : (defaultBody != null ? defaultBody : "");

		String renderedTitle = interpolate(titleTemplate, params);
		String renderedBody = interpolate(bodyTemplate, params);
		return new RenderedContent(renderedTitle, renderedBody);
	}

	private String interpolate(String text, Map<String, Object> params) {
		if (text == null || params == null || params.isEmpty()) {
			return text != null ? text : "";
		}
		String result = text;
		for (Map.Entry<String, Object> entry : params.entrySet()) {
			String placeholder = "${" + entry.getKey() + "}";
			String valStr = entry.getValue() != null ? String.valueOf(entry.getValue()) : "";
			result = result.replace(placeholder, valStr);
		}
		return result;
	}
}
