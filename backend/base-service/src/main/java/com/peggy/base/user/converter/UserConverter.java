package com.peggy.base.user.converter;

import com.peggy.base.user.dto.UserDTO;
import com.peggy.base.user.entity.User;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

/**
 * MapStruct converter between {@code User} entity and {@code UserDTO}.
 */
@Mapper(componentModel = "spring")
public interface UserConverter {

	UserConverter INSTANCE = Mappers.getMapper(UserConverter.class);

	UserDTO toDto(User entity);

	User toEntity(UserDTO dto);
}
