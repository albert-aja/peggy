package com.peggy.base.masterdata.converter;

import com.peggy.base.masterdata.dto.MerchantDTO;
import com.peggy.base.masterdata.entity.Merchant;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

@Mapper(componentModel = "spring")
public interface MerchantConverter {

	MerchantConverter INSTANCE = Mappers.getMapper(MerchantConverter.class);

	MerchantDTO toDto(Merchant entity);

	Merchant toEntity(MerchantDTO dto);
}
