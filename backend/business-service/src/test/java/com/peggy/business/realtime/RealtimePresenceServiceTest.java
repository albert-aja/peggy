package com.peggy.business.realtime;

import com.peggy.business.realtime.dto.CollaboratorPresenceDto;
import com.peggy.business.realtime.service.RealtimePresenceService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

import java.util.List;

import static org.junit.jupiter.api.Assertions.*;

public class RealtimePresenceServiceTest {

    private RealtimePresenceService presenceService;

    @BeforeEach
    void setUp() {
        presenceService = new RealtimePresenceService();
    }

    @Test
    void testRecordJoinAndGetCollaborators() {
        CollaboratorPresenceDto joined = presenceService.recordJoin(100L, 1L, "Alice", "https://example.com/alice.png");
        assertNotNull(joined);
        assertEquals("Alice", joined.getUserName());
        assertEquals("ONLINE", joined.getStatus());
        assertEquals(100L, joined.getPocketId());

        List<CollaboratorPresenceDto> list = presenceService.getCollaborators(100L);
        assertEquals(1, list.size());
        assertEquals("Alice", list.get(0).getUserName());
    }

    @Test
    void testRecordTypingTransition() {
        presenceService.recordJoin(100L, 1L, "Alice", null);

        // Start typing
        CollaboratorPresenceDto typing = presenceService.recordTyping(100L, 1L, "Allocating funds", true);
        assertNotNull(typing);
        assertEquals("TYPING", typing.getStatus());
        assertEquals("Allocating funds", typing.getAction());

        // Stop typing
        CollaboratorPresenceDto stopped = presenceService.recordTyping(100L, 1L, null, false);
        assertNotNull(stopped);
        assertEquals("ONLINE", stopped.getStatus());
        assertEquals("Viewing pocket", stopped.getAction());
    }

    @Test
    void testRecordHeartbeat() {
        presenceService.recordJoin(100L, 1L, "Bob", null);
        CollaboratorPresenceDto hb = presenceService.recordHeartbeat(100L, 1L);
        assertNotNull(hb);
        assertTrue(hb.getLastActiveTime() > 0);
    }

    @Test
    void testRecordLeave() {
        presenceService.recordJoin(100L, 1L, "Charlie", null);
        presenceService.recordJoin(100L, 2L, "David", null);

        assertEquals(2, presenceService.getCollaborators(100L).size());

        CollaboratorPresenceDto left = presenceService.recordLeave(100L, 1L);
        assertNotNull(left);
        assertEquals("OFFLINE", left.getStatus());

        List<CollaboratorPresenceDto> remaining = presenceService.getCollaborators(100L);
        assertEquals(1, remaining.size());
        assertEquals("David", remaining.get(0).getUserName());
    }

    @Test
    void testTelemetryMetrics() {
        presenceService.recordJoin(101L, 1L, "User1", null);
        presenceService.recordJoin(102L, 2L, "User2", null);

        assertEquals(2, presenceService.getActiveRoomsCount());
        assertEquals(2, presenceService.getTotalActiveCollaborators());
    }
}
