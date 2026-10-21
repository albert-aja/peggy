package com.peggy.base.masterdata.converter;

import com.peggy.base.masterdata.dto.MasterDataRequestDTO;
import com.peggy.base.masterdata.dto.MasterDataRequestDetailDTO;
import com.peggy.base.masterdata.dto.PendingPocketIntentDTO;
import com.peggy.base.masterdata.entity.MasterDataRequest;
import com.peggy.base.masterdata.entity.PendingPocketIntent;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

@Mapper(componentModel = "spring")
public interface MasterDataRequestConverter {

	MasterDataRequestConverter INSTANCE = Mappers.getMapper(MasterDataRequestConverter.class);

	MasterDataRequestDTO toDto(MasterDataRequest entity);

	MasterDataRequest toEntity(MasterDataRequestDTO dto);

	MasterDataRequestDetailDTO toDetailDto(MasterDataRequest entity);

	PendingPocketIntentDTO toIntentDto(PendingPocketIntent entity);
}
