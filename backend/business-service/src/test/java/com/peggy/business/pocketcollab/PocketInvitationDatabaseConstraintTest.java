package com.peggy.business.pocketcollab;

import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.embedded.EmbeddedDatabase;
import org.springframework.jdbc.datasource.embedded.EmbeddedDatabaseBuilder;
import org.springframework.jdbc.datasource.embedded.EmbeddedDatabaseType;

import java.sql.SQLException;
import java.time.LocalDateTime;

import static org.junit.jupiter.api.Assertions.*;

class PocketInvitationDatabaseConstraintTest {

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
	@DisplayName("Pocket membership uniqueness constraint prevents duplicate memberships for same (pocket_id, user_id)")
	void testUniquePocketMembershipConstraint() {
		Long pocketId = 1L;
		Long userId = 100L;
		Long roleId = 10L;

		// First insert succeeds
		jdbcTemplate.update(
				"INSERT INTO pocket_users (pocket_id, user_id, role_id) VALUES (?, ?, ?)",
				pocketId, userId, roleId
		);

		// Second insert with same pocket_id and user_id MUST fail with unique constraint violation
		assertThrows(Exception.class, () ->
				jdbcTemplate.update(
						"INSERT INTO pocket_users (pocket_id, user_id, role_id) VALUES (?, ?, ?)",
						pocketId, userId, roleId
				)
		);
	}

	@Test
	@DisplayName("Partial unique index prevents multiple pending invitations for same (pocket_id, invited_user_id)")
	void testPartialUniqueIndexPreventsMultiplePending() {
		Long pocketId = 1L;
		Long invitedUserId = 200L;
		Long inviterId = 100L;
		LocalDateTime expiresAt = LocalDateTime.now().plusDays(7);

		// First pending invitation succeeds
		jdbcTemplate.update(
				"INSERT INTO pocket_invitations (pocket_id, invited_user_id, invited_by, role, status, expires_at) " +
						"VALUES (?, ?, ?, 'member', 'pending', ?)",
				pocketId, invitedUserId, inviterId, expiresAt
		);

		// Second pending invitation for the same user and pocket MUST fail with unique constraint violation
		assertThrows(Exception.class, () ->
				jdbcTemplate.update(
						"INSERT INTO pocket_invitations (pocket_id, invited_user_id, invited_by, role, status, expires_at) " +
								"VALUES (?, ?, ?, 'admin', 'pending', ?)",
						pocketId, invitedUserId, inviterId, expiresAt
				)
		);
	}

	@Test
	@DisplayName("Partial unique index allows future invitation after previous invitation is accepted, rejected, cancelled, or expired")
	void testPartialUniqueIndexAllowsFutureInvitationAfterTerminalState() {
		Long pocketId = 1L;
		Long invitedUserId = 200L;
		Long inviterId = 100L;
		LocalDateTime expiresAt = LocalDateTime.now().plusDays(7);

		// First pending invitation
		jdbcTemplate.update(
				"INSERT INTO pocket_invitations (id, pocket_id, invited_user_id, invited_by, role, status, expires_at) " +
						"VALUES (1, ?, ?, ?, 'member', 'pending', ?)",
				pocketId, invitedUserId, inviterId, expiresAt
		);

		// Transition earlier invitation to terminal state 'rejected'
		jdbcTemplate.update(
				"UPDATE pocket_invitations SET status = 'rejected', responded_at = CURRENT_TIMESTAMP WHERE id = 1"
		);

		// New invitation for the same (pocket_id, invited_user_id) MUST succeed because status is not pending!
		assertDoesNotThrow(() ->
				jdbcTemplate.update(
						"INSERT INTO pocket_invitations (id, pocket_id, invited_user_id, invited_by, role, status, expires_at) " +
								"VALUES (2, ?, ?, ?, 'member', 'pending', ?)",
						pocketId, invitedUserId, inviterId, expiresAt
				)
		);
	}
}
