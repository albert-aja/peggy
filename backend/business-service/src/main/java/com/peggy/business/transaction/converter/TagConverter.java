package com.peggy.business.transaction.converter;

import com.peggy.business.transaction.dto.TagDTO;
import com.peggy.business.transaction.entity.Tag;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

@Mapper(componentModel = "spring")
public interface TagConverter {

	TagConverter INSTANCE = Mappers.getMapper(TagConverter.class);

	TagDTO toDto(Tag entity);

	Tag toEntity(TagDTO dto);
}
