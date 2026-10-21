package com.peggy.base.masterdata.converter;

import com.peggy.base.masterdata.dto.InstitutionDTO;
import com.peggy.base.masterdata.entity.Institution;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

@Mapper(componentModel = "spring")
public interface InstitutionConverter {

	InstitutionConverter INSTANCE = Mappers.getMapper(InstitutionConverter.class);

	InstitutionDTO toDto(Institution entity);

	Institution toEntity(InstitutionDTO dto);
}
