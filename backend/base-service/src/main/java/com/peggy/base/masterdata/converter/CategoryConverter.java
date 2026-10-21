package com.peggy.base.masterdata.converter;

import com.peggy.base.masterdata.dto.CategoryDTO;
import com.peggy.base.masterdata.entity.Category;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

@Mapper(componentModel = "spring")
public interface CategoryConverter {

	CategoryConverter INSTANCE = Mappers.getMapper(CategoryConverter.class);

	CategoryDTO toDto(Category entity);

	Category toEntity(CategoryDTO dto);
}
