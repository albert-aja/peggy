package com.peggy.business.pocketcollab.converter;

import com.peggy.business.pocketcollab.dto.PocketInvitationDTO;
import com.peggy.business.pocketcollab.entity.PocketInvitation;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

@Mapper(componentModel = "spring")
public interface PocketInvitationConverter {

	PocketInvitationConverter INSTANCE = Mappers.getMapper(PocketInvitationConverter.class);

	PocketInvitationDTO toDto(PocketInvitation entity);

	PocketInvitation toEntity(PocketInvitationDTO dto);
}
