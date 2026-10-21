package com.peggy.business.merchantpreference.converter;

import com.peggy.business.merchantpreference.dto.MerchantPreferenceDTO;
import com.peggy.business.merchantpreference.entity.MerchantPreference;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

@Mapper(componentModel = "spring")
public interface MerchantPreferenceConverter {

	MerchantPreferenceConverter INSTANCE = Mappers.getMapper(MerchantPreferenceConverter.class);

	MerchantPreferenceDTO toDto(MerchantPreference entity);

	MerchantPreference toEntity(MerchantPreferenceDTO dto);
}
