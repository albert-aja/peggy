package com.peggy.business.transfer.converter;

import com.peggy.business.transfer.dto.TransferDTO;
import com.peggy.business.transfer.entity.Transfer;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

/**
 * MapStruct converter between {@code Transfer} entity and {@code TransferDTO}.
 */
@Mapper(componentModel = "spring")
public interface TransferConverter {

	TransferConverter INSTANCE = Mappers.getMapper(TransferConverter.class);

	TransferDTO toDto(Transfer entity);

	Transfer toEntity(TransferDTO dto);
}
