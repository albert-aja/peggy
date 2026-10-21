package com.peggy.business.transaction.converter;

import com.peggy.business.transaction.dto.TransactionEntityDTO;
import com.peggy.business.transaction.entity.TransactionEntity;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

@Mapper(componentModel = "spring")
public interface TransactionEntityConverter {

	TransactionEntityConverter INSTANCE = Mappers.getMapper(TransactionEntityConverter.class);

	TransactionEntityDTO toDto(TransactionEntity entity);

	TransactionEntity toEntity(TransactionEntityDTO dto);
}
