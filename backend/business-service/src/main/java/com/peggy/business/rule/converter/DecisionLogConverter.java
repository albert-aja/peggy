package com.peggy.business.rule.converter;

import com.peggy.business.rule.dto.DecisionLogDTO;
import com.peggy.business.rule.entity.DecisionLog;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

@Mapper(componentModel = "spring")
public interface DecisionLogConverter {

	DecisionLogConverter INSTANCE = Mappers.getMapper(DecisionLogConverter.class);

	DecisionLogDTO toDto(DecisionLog entity);

	DecisionLog toEntity(DecisionLogDTO dto);
}
