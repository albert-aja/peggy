package com.peggy.business.transaction;

import com.peggy.business.transaction.dto.TransactionDTO;
import com.peggy.business.transaction.support.NoteTags;
import com.peggy.business.transaction.controller.TransactionController;
import com.peggy.business.transaction.converter.TransactionConverter;
import com.peggy.business.transaction.entity.Transaction;
import com.peggy.business.transaction.service.TransactionService;
import com.peggy.business.infrastructure.cache.RedisService;
import org.junit.jupiter.api.Test;

import java.util.List;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

class NoteTagsTest {
    @Test
    void controllerFiltersOwnedListByPocketAndTagMode() {
        TransactionService service = mock(TransactionService.class);
        TransactionController controller = new TransactionController(
                service, TransactionConverter.INSTANCE, mock(RedisService.class));
        Transaction trip = new Transaction();
        trip.setPocketId(1L);
        trip.setMetadata("{\"description\":\"#trip #work\"}");
        Transaction work = new Transaction();
        work.setPocketId(2L);
        work.setMetadata("{\"description\":\"#work\"}");
        when(service.listByUserId(7L)).thenReturn(List.of(trip, work));
        assertEquals(1, controller.list(7L, null, List.of("trip", "work"), "all").getData().size());
        assertEquals(2, controller.list(7L, null, List.of("trip", "work"), "any").getData().size());
        assertEquals(1, controller.list(7L, 1L, List.of("work"), "any").getData().size());
        assertThrows(RuntimeException.class, () -> controller.list(7L, null, List.of(), "invalid"));
        verify(service, never()).listByPocketId(anyLong());
    }

    @Test
    void parsesSameTokensAsMobileAndWeb() {
        assertEquals(List.of("vacation2026", "café", "trip"),
                NoteTags.extract("Trip #Vacation2026 #café #TRIP #trip #1 page#anchor ##no a&#b"));
        assertTrue(NoteTags.extract("#" + "a".repeat(41)).isEmpty());
    }

    @Test
    void retainsDescriptionAndSplitTagsInDtoAndFiltersAnyOrAll() {
        String metadata = NoteTags.withDescription(
                "{\"splits\":[{\"amount\":30,\"note\":\"#Work\"}],\"receipt\":\"keep\"}",
                "#Trip");
        TransactionDTO dto = new TransactionDTO();
        dto.setMetadata(metadata);
        assertEquals("#Trip", dto.getDescription());
        assertEquals(List.of("trip", "work"), dto.getTags());
        assertEquals("keep", NoteTags.metadata(metadata).path("receipt").asText());
        assertTrue(NoteTags.matches(dto.getTags(), List.of("#TRIP", "missing"), false));
        assertFalse(NoteTags.matches(dto.getTags(), List.of("trip", "missing"), true));
        assertTrue(NoteTags.matches(dto.getTags(), List.of("trip", "work"), true));
        assertThrows(RuntimeException.class, () -> NoteTags.metadata("invalid"));
    }
}
