package com.peggy.base.auth.converter;

import com.peggy.base.auth.dto.AuthRoleTemplateDTO;
import com.peggy.base.auth.entity.AuthRoleTemplate;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

/**
 * MapStruct converter between {@code AuthRoleTemplate} entity and {@code AuthRoleTemplateDTO}.
 */
@Mapper(componentModel = "spring")
public interface AuthRoleTemplateConverter {

	AuthRoleTemplateConverter INSTANCE = Mappers.getMapper(AuthRoleTemplateConverter.class);

	AuthRoleTemplateDTO toDto(AuthRoleTemplate entity);

	AuthRoleTemplate toEntity(AuthRoleTemplateDTO dto);
}
