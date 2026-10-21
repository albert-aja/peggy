package com.peggy.business.goal.converter;

import com.peggy.business.goal.dto.DepositDTO;
import com.peggy.business.goal.entity.Deposit;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

@Mapper(componentModel = "spring")
public interface DepositConverter {

	DepositConverter INSTANCE = Mappers.getMapper(DepositConverter.class);

	DepositDTO toDto(Deposit entity);

	Deposit toEntity(DepositDTO dto);
}
