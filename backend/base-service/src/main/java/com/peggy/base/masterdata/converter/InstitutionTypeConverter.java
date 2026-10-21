package com.peggy.base.masterdata.converter;

import com.peggy.base.masterdata.dto.InstitutionTypeDTO;
import com.peggy.base.masterdata.entity.InstitutionType;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

@Mapper(componentModel = "spring")
public interface InstitutionTypeConverter {

	InstitutionTypeConverter INSTANCE = Mappers.getMapper(InstitutionTypeConverter.class);

	InstitutionTypeDTO toDto(InstitutionType entity);

	InstitutionType toEntity(InstitutionTypeDTO dto);
}
