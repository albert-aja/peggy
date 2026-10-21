package com.peggy.business.goal.converter;

import com.peggy.business.goal.dto.GoalDTO;
import com.peggy.business.goal.entity.Goal;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

/**
 * MapStruct converter between {@code Goal} entity and {@code GoalDTO}.
 */
@Mapper(componentModel = "spring")
public interface GoalConverter {

	GoalConverter INSTANCE = Mappers.getMapper(GoalConverter.class);

	GoalDTO toDto(Goal entity);

	Goal toEntity(GoalDTO dto);
}
