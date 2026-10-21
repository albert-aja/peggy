package com.peggy.business.transaction.converter;

import com.peggy.business.transaction.dto.TransactionTagDTO;
import com.peggy.business.transaction.entity.TransactionTag;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

@Mapper(componentModel = "spring")
public interface TransactionTagConverter {

	TransactionTagConverter INSTANCE = Mappers.getMapper(TransactionTagConverter.class);

	TransactionTagDTO toDto(TransactionTag entity);

	TransactionTag toEntity(TransactionTagDTO dto);
}
