package com.peggy.business.recurring.converter;

import com.peggy.business.recurring.dto.ExecutionLogDTO;
import com.peggy.business.recurring.entity.ExecutionLog;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

@Mapper(componentModel = "spring")
public interface ExecutionLogConverter {

	ExecutionLogConverter INSTANCE = Mappers.getMapper(ExecutionLogConverter.class);

	ExecutionLogDTO toDto(ExecutionLog entity);

	ExecutionLog toEntity(ExecutionLogDTO dto);
}
