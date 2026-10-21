package com.peggy.base.masterdata.converter;

import com.peggy.base.masterdata.dto.PocketTypeDTO;
import com.peggy.base.masterdata.entity.PocketType;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

@Mapper(componentModel = "spring")
public interface PocketTypeConverter {

	PocketTypeConverter INSTANCE = Mappers.getMapper(PocketTypeConverter.class);

	PocketTypeDTO toDto(PocketType entity);

	PocketType toEntity(PocketTypeDTO dto);
}
