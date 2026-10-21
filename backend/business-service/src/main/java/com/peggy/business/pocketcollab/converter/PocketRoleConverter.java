package com.peggy.business.pocketcollab.converter;

import com.peggy.business.pocketcollab.dto.PocketRoleDTO;
import com.peggy.business.pocketcollab.entity.PocketRole;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

@Mapper(componentModel = "spring")
public interface PocketRoleConverter {

	PocketRoleConverter INSTANCE = Mappers.getMapper(PocketRoleConverter.class);

	PocketRoleDTO toDto(PocketRole entity);

	PocketRole toEntity(PocketRoleDTO dto);
}
