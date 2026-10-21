package com.peggy.business.contact;

import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.embedded.EmbeddedDatabase;
import org.springframework.jdbc.datasource.embedded.EmbeddedDatabaseBuilder;
import org.springframework.jdbc.datasource.embedded.EmbeddedDatabaseType;

import java.time.LocalDateTime;

import static org.junit.jupiter.api.Assertions.*;

class ContactDatabaseConstraintTest {

	private EmbeddedDatabase db;
	private JdbcTemplate jdbcTemplate;

	@BeforeEach
	void setUp() {
		db = new EmbeddedDatabaseBuilder()
				.setType(EmbeddedDatabaseType.H2)
				.addScript("schema-test.sql")
				.build();
		jdbcTemplate = new JdbcTemplate(db);
	}

	@AfterEach
	void tearDown() {
		if (db != null) {
			db.shutdown();
		}
	}

	@Test
	@DisplayName("Contact pair ordering constraint ck_contact_order enforces user_id_1 < user_id_2")
	void testContactOrderingConstraint() {
		// Valid canonical order (100 < 200) succeeds
		jdbcTemplate.update(
				"INSERT INTO contacts (user_id_1, user_id_2, status, requested_by) VALUES (?, ?, 'pending', ?)",
				100L, 200L, 100L
		);

		// Non-canonical order (200 > 100) violates check constraint
		assertThrows(Exception.class, () ->
				jdbcTemplate.update(
						"INSERT INTO contacts (user_id_1, user_id_2, status, requested_by) VALUES (?, ?, 'pending', ?)",
						200L, 100L, 200L
				)
		);

		// Self-contact (100 == 100) violates check constraint
		assertThrows(Exception.class, () ->
				jdbcTemplate.update(
						"INSERT INTO contacts (user_id_1, user_id_2, status, requested_by) VALUES (?, ?, 'pending', ?)",
						100L, 100L, 100L
				)
		);
	}

	@Test
	@DisplayName("Contact pair uniqueness constraint uq_contact_pair prevents duplicate contact records")
	void testContactUniquenessConstraint() {
		jdbcTemplate.update(
				"INSERT INTO contacts (user_id_1, user_id_2, status, requested_by) VALUES (?, ?, 'pending', ?)",
				10L, 20L, 10L
		);

		// Duplicate insert fails
		assertThrows(Exception.class, () ->
				jdbcTemplate.update(
						"INSERT INTO contacts (user_id_1, user_id_2, status, requested_by) VALUES (?, ?, 'pending', ?)",
						10L, 20L, 10L
				)
		);
	}

	@Test
	@DisplayName("Recent interactions self-interaction constraint ck_not_self_interaction prevents user_id = other_user_id")
	void testRecentInteractionNotSelfConstraint() {
		// Self interaction must fail
		assertThrows(Exception.class, () ->
				jdbcTemplate.update(
						"INSERT INTO recent_interactions (user_id, other_user_id, last_interacted_at, score) VALUES (?, ?, ?, 1.0)",
						50L, 50L, LocalDateTime.now()
				)
		);

		// Valid distinct pair succeeds
		assertDoesNotThrow(() ->
				jdbcTemplate.update(
						"INSERT INTO recent_interactions (user_id, other_user_id, last_interacted_at, score) VALUES (?, ?, ?, 1.0)",
						50L, 60L, LocalDateTime.now()
				)
		);
	}

	@Test
	@DisplayName("Notification recipient uniqueness constraint uq_notification_recipient prevents duplicate recipient entries")
	void testNotificationRecipientConstraint() {
		jdbcTemplate.update(
				"INSERT INTO notifications (id, notification_type, category, priority, template_key) VALUES (?, 'pocket.invitation_received', 'POCKET', 'HIGH', 'pocket.invitation_received')",
				999L
		);

		jdbcTemplate.update(
				"INSERT INTO notification_recipients (notification_id, recipient_user_id, rendered_title, rendered_body) VALUES (?, ?, 'Title', 'Body')",
				999L, 100L
		);

		// Duplicate recipient entry for same notification fails
		assertThrows(Exception.class, () ->
				jdbcTemplate.update(
						"INSERT INTO notification_recipients (notification_id, recipient_user_id, rendered_title, rendered_body) VALUES (?, ?, 'Title', 'Body')",
						999L, 100L
				)
		);
	}
}
