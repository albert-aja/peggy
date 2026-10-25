package com.peggy.business.realtime.dto;

import com.fasterxml.jackson.annotation.JsonInclude;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.io.Serializable;
import java.util.List;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
@JsonInclude(JsonInclude.Include.NON_NULL)
public class PocketRoomPresenceDto implements Serializable {
    private static final long serialVersionUID = 1L;

    private Long pocketId;
    private String roomName;
    private Integer activeUserCount;
    private List<CollaboratorPresenceDto> collaborators;
}
