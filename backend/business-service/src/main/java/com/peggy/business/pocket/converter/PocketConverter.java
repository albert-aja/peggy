package com.peggy.business.pocket.converter;

import com.peggy.business.pocket.dto.PocketDTO;
import com.peggy.business.pocket.entity.Pocket;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

/**
 * MapStruct converter between {@code Pocket} entity and {@code PocketDTO}.
 */
@Mapper(componentModel = "spring")
public interface PocketConverter {

	PocketConverter INSTANCE = Mappers.getMapper(PocketConverter.class);

	PocketDTO toDto(Pocket entity);

	Pocket toEntity(PocketDTO dto);
}
