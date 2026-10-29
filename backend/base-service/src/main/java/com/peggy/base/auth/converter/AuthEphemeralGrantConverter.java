package com.peggy.base.auth.converter;

import com.peggy.base.auth.dto.AuthEphemeralGrantDTO;
import com.peggy.base.auth.entity.AuthEphemeralGrant;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

/**
 * MapStruct converter between {@code AuthEphemeralGrant} and {@code AuthEphemeralGrantDTO}.
 */
@Mapper(componentModel = "spring")
public interface AuthEphemeralGrantConverter {

	AuthEphemeralGrantConverter INSTANCE = Mappers.getMapper(AuthEphemeralGrantConverter.class);

	AuthEphemeralGrantDTO toDto(AuthEphemeralGrant entity);

	AuthEphemeralGrant toEntity(AuthEphemeralGrantDTO dto);
}
