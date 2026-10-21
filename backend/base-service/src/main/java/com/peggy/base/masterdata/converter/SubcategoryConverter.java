package com.peggy.base.masterdata.converter;

import com.peggy.base.masterdata.dto.SubcategoryDTO;
import com.peggy.base.masterdata.entity.Subcategory;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

@Mapper(componentModel = "spring")
public interface SubcategoryConverter {

	SubcategoryConverter INSTANCE = Mappers.getMapper(SubcategoryConverter.class);

	SubcategoryDTO toDto(Subcategory entity);

	Subcategory toEntity(SubcategoryDTO dto);
}
