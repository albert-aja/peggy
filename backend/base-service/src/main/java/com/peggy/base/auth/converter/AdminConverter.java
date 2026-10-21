package com.peggy.base.auth.converter;

import com.peggy.base.auth.dto.AdminDTO;
import com.peggy.base.auth.entity.Admin;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

/**
 * MapStruct converter between {@code Admin} entity and {@code AdminDTO}.
 */
@Mapper(componentModel = "spring")
public interface AdminConverter {

	AdminConverter INSTANCE = Mappers.getMapper(AdminConverter.class);

	AdminDTO toDto(Admin entity);

	Admin toEntity(AdminDTO dto);
}
