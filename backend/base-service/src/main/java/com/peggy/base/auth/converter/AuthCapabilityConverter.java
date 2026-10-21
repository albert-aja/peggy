package com.peggy.base.auth.converter;

import com.peggy.base.auth.dto.AuthCapabilityDTO;
import com.peggy.base.auth.entity.AuthCapability;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

/**
 * MapStruct converter between {@code AuthCapability} entity and {@code AuthCapabilityDTO}.
 */
@Mapper(componentModel = "spring")
public interface AuthCapabilityConverter {

	AuthCapabilityConverter INSTANCE = Mappers.getMapper(AuthCapabilityConverter.class);

	AuthCapabilityDTO toDto(AuthCapability entity);

	AuthCapability toEntity(AuthCapabilityDTO dto);
}
