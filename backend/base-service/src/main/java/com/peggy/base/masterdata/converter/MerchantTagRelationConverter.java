package com.peggy.base.masterdata.converter;

import com.peggy.base.masterdata.dto.MerchantTagRelationDTO;
import com.peggy.base.masterdata.entity.MerchantTagRelation;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

@Mapper(componentModel = "spring")
public interface MerchantTagRelationConverter {

	MerchantTagRelationConverter INSTANCE = Mappers.getMapper(MerchantTagRelationConverter.class);

	MerchantTagRelationDTO toDto(MerchantTagRelation entity);

	MerchantTagRelation toEntity(MerchantTagRelationDTO dto);
}
