package com.peggy.base.masterdata.converter;

import com.peggy.base.masterdata.dto.TranslationDTO;
import com.peggy.base.masterdata.entity.Translation;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

@Mapper(componentModel = "spring")
public interface TranslationConverter {

	TranslationConverter INSTANCE = Mappers.getMapper(TranslationConverter.class);

	TranslationDTO toDto(Translation entity);

	Translation toEntity(TranslationDTO dto);
}
