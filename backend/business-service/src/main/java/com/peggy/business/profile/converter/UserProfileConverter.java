package com.peggy.business.profile.converter;

import com.peggy.business.profile.dto.UserProfileDTO;
import com.peggy.business.profile.entity.UserProfile;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

@Mapper(componentModel = "spring")
public interface UserProfileConverter {

	UserProfileConverter INSTANCE = Mappers.getMapper(UserProfileConverter.class);

	UserProfileDTO toDto(UserProfile entity);

	UserProfile toEntity(UserProfileDTO dto);
}
