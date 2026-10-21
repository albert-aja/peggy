package com.peggy.base.auth.converter;

import com.peggy.base.auth.dto.AuthRoleTemplateCapabilityDTO;
import com.peggy.base.auth.entity.AuthRoleTemplateCapability;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

/**
 * MapStruct converter between {@code AuthRoleTemplateCapability} entity and {@code AuthRoleTemplateCapabilityDTO}.
 */
@Mapper(componentModel = "spring")
public interface AuthRoleTemplateCapabilityConverter {

	AuthRoleTemplateCapabilityConverter INSTANCE = Mappers.getMapper(AuthRoleTemplateCapabilityConverter.class);

	AuthRoleTemplateCapabilityDTO toDto(AuthRoleTemplateCapability entity);

	AuthRoleTemplateCapability toEntity(AuthRoleTemplateCapabilityDTO dto);
}
