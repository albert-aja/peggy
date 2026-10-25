package com.peggy.business.realtime.service;

import com.peggy.business.realtime.dto.CollaboratorPresenceDto;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.util.*;
import java.util.concurrent.ConcurrentHashMap;

@Slf4j
@Service
public class RealtimePresenceService {

    // pocketId -> (userId -> CollaboratorPresenceDto)
    private final Map<Long, Map<Long, CollaboratorPresenceDto>> pocketPresenceMap = new ConcurrentHashMap<>();

    // Inactivity timeout in milliseconds (60 seconds)
    private static final long INACTIVITY_TIMEOUT_MS = 60_000L;

    public CollaboratorPresenceDto recordJoin(Long pocketId, Long userId, String userName, String avatarUrl) {
        if (pocketId == null || userId == null) return null;
        Map<Long, CollaboratorPresenceDto> room = pocketPresenceMap.computeIfAbsent(pocketId, k -> new ConcurrentHashMap<>());

        CollaboratorPresenceDto dto = CollaboratorPresenceDto.builder()
                .pocketId(pocketId)
                .userId(userId)
                .userName(userName != null && !userName.isBlank() ? userName : "User #" + userId)
                .avatarUrl(avatarUrl)
                .status("ONLINE")
                .action("Viewing pocket")
                .lastActiveTime(System.currentTimeMillis())
                .build();

        room.put(userId, dto);
        log.debug("User {} joined pocket room {}", userId, pocketId);
        return dto;
    }

    public CollaboratorPresenceDto recordLeave(Long pocketId, Long userId) {
        if (pocketId == null || userId == null) return null;
        Map<Long, CollaboratorPresenceDto> room = pocketPresenceMap.get(pocketId);
        if (room != null) {
            CollaboratorPresenceDto removed = room.remove(userId);
            if (room.isEmpty()) {
                pocketPresenceMap.remove(pocketId);
            }
            if (removed != null) {
                removed.setStatus("OFFLINE");
                return removed;
            }
        }
        return null;
    }

    public CollaboratorPresenceDto recordHeartbeat(Long pocketId, Long userId) {
        if (pocketId == null || userId == null) return null;
        Map<Long, CollaboratorPresenceDto> room = pocketPresenceMap.get(pocketId);
        if (room != null) {
            CollaboratorPresenceDto dto = room.get(userId);
            if (dto != null) {
                dto.setLastActiveTime(System.currentTimeMillis());
                if ("OFFLINE".equalsIgnoreCase(dto.getStatus())) {
                    dto.setStatus("ONLINE");
                }
                return dto;
            }
        }
        return null;
    }

    public CollaboratorPresenceDto recordTyping(Long pocketId, Long userId, String action, boolean isTyping) {
        if (pocketId == null || userId == null) return null;
        Map<Long, CollaboratorPresenceDto> room = pocketPresenceMap.get(pocketId);
        if (room != null) {
            CollaboratorPresenceDto dto = room.get(userId);
            if (dto != null) {
                dto.setLastActiveTime(System.currentTimeMillis());
                dto.setStatus(isTyping ? "TYPING" : "ONLINE");
                if (action != null && !action.isBlank()) {
                    dto.setAction(action);
                } else if (!isTyping) {
                    dto.setAction("Viewing pocket");
                }
                return dto;
            }
        }
        return null;
    }

    public List<CollaboratorPresenceDto> getCollaborators(Long pocketId) {
        if (pocketId == null) return Collections.emptyList();
        cleanupStale(pocketId);
        Map<Long, CollaboratorPresenceDto> room = pocketPresenceMap.get(pocketId);
        if (room == null || room.isEmpty()) {
            return Collections.emptyList();
        }
        return new ArrayList<>(room.values());
    }

    public void cleanupStale(Long pocketId) {
        Map<Long, CollaboratorPresenceDto> room = pocketPresenceMap.get(pocketId);
        if (room == null) return;

        long now = System.currentTimeMillis();
        room.entrySet().removeIf(entry -> (now - entry.getValue().getLastActiveTime()) > INACTIVITY_TIMEOUT_MS);

        if (room.isEmpty()) {
            pocketPresenceMap.remove(pocketId);
        }
    }

    public int getActiveRoomsCount() {
        return pocketPresenceMap.size();
    }

    public int getTotalActiveCollaborators() {
        int total = 0;
        for (Map<Long, CollaboratorPresenceDto> room : pocketPresenceMap.values()) {
            total += room.size();
        }
        return total;
    }

    public List<com.peggy.business.realtime.dto.PocketRoomPresenceDto> getAllPocketRoomPresence() {
        List<com.peggy.business.realtime.dto.PocketRoomPresenceDto> result = new ArrayList<>();
        for (Long pocketId : new HashSet<>(pocketPresenceMap.keySet())) {
            cleanupStale(pocketId);
            List<CollaboratorPresenceDto> collaborators = getCollaborators(pocketId);
            if (!collaborators.isEmpty()) {
                result.add(com.peggy.business.realtime.dto.PocketRoomPresenceDto.builder()
                        .pocketId(pocketId)
                        .roomName("Pocket #" + pocketId)
                        .activeUserCount(collaborators.size())
                        .collaborators(collaborators)
                        .build());
            }
        }
        return result;
    }
}
