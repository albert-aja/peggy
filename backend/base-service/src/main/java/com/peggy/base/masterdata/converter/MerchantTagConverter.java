package com.peggy.base.masterdata.converter;

import com.peggy.base.masterdata.dto.MerchantTagDTO;
import com.peggy.base.masterdata.entity.MerchantTag;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

@Mapper(componentModel = "spring")
public interface MerchantTagConverter {

	MerchantTagConverter INSTANCE = Mappers.getMapper(MerchantTagConverter.class);

	MerchantTagDTO toDto(MerchantTag entity);

	MerchantTag toEntity(MerchantTagDTO dto);
}
