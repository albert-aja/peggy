package com.peggy.business.subpocket.converter;

import com.peggy.business.subpocket.dto.SubpocketDTO;
import com.peggy.business.subpocket.entity.Subpocket;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

@Mapper(componentModel = "spring")
public interface SubpocketConverter {

	SubpocketConverter INSTANCE = Mappers.getMapper(SubpocketConverter.class);

	SubpocketDTO toDto(Subpocket entity);

	Subpocket toEntity(SubpocketDTO dto);
}
