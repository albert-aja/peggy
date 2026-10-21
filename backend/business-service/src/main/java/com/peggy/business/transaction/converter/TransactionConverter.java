package com.peggy.business.transaction.converter;

import com.peggy.business.transaction.dto.TransactionDTO;
import com.peggy.business.transaction.entity.Transaction;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

/**
 * MapStruct converter between {@code Transaction} entity and {@code TransactionDTO}.
 */
@Mapper(componentModel = "spring")
public interface TransactionConverter {

	TransactionConverter INSTANCE = Mappers.getMapper(TransactionConverter.class);

	TransactionDTO toDto(Transaction entity);

	Transaction toEntity(TransactionDTO dto);
}
