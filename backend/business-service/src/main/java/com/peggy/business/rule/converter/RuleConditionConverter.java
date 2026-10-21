package com.peggy.business.rule.converter;

import com.peggy.business.rule.dto.RuleConditionDTO;
import com.peggy.business.rule.entity.RuleCondition;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

@Mapper(componentModel = "spring")
public interface RuleConditionConverter {

	RuleConditionConverter INSTANCE = Mappers.getMapper(RuleConditionConverter.class);

	RuleConditionDTO toDto(RuleCondition entity);

	RuleCondition toEntity(RuleConditionDTO dto);
}
