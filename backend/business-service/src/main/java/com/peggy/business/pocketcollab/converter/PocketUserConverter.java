package com.peggy.business.pocketcollab.converter;

import com.peggy.business.pocketcollab.dto.PocketUserDTO;
import com.peggy.business.pocketcollab.entity.PocketUser;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

@Mapper(componentModel = "spring")
public interface PocketUserConverter {

	PocketUserConverter INSTANCE = Mappers.getMapper(PocketUserConverter.class);

	PocketUserDTO toDto(PocketUser entity);

	PocketUser toEntity(PocketUserDTO dto);
}
