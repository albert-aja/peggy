package com.peggy.base.masterdata.converter;

import com.peggy.base.masterdata.dto.CountryDTO;
import com.peggy.base.masterdata.entity.Country;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

@Mapper(componentModel = "spring")
public interface CountryConverter {

	CountryConverter INSTANCE = Mappers.getMapper(CountryConverter.class);

	CountryDTO toDto(Country entity);

	Country toEntity(CountryDTO dto);
}
