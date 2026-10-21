package com.peggy.base.masterdata.converter;

import com.peggy.base.masterdata.dto.CurrencyDTO;
import com.peggy.base.masterdata.entity.Currency;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

@Mapper(componentModel = "spring")
public interface CurrencyConverter {

	CurrencyConverter INSTANCE = Mappers.getMapper(CurrencyConverter.class);

	CurrencyDTO toDto(Currency entity);

	Currency toEntity(CurrencyDTO dto);
}
