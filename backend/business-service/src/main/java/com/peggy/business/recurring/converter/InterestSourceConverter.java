package com.peggy.business.recurring.converter;

import com.peggy.business.recurring.dto.InterestSourceDTO;
import com.peggy.business.recurring.entity.InterestSource;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

@Mapper(componentModel = "spring")
public interface InterestSourceConverter {

	InterestSourceConverter INSTANCE = Mappers.getMapper(InterestSourceConverter.class);

	InterestSourceDTO toDto(InterestSource entity);

	InterestSource toEntity(InterestSourceDTO dto);
}
