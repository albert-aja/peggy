package com.peggy.base.auth.converter;

import com.peggy.base.auth.dto.AuthDTO;
import com.peggy.base.auth.entity.Auth;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

/**
 * MapStruct converter between {@code Auth} entity and {@code AuthDTO}.
 */
@Mapper(componentModel = "spring")
public interface AuthConverter {

	AuthConverter INSTANCE = Mappers.getMapper(AuthConverter.class);

	AuthDTO toDto(Auth entity);

	Auth toEntity(AuthDTO dto);
}
