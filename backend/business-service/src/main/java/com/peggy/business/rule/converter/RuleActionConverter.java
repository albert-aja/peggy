package com.peggy.business.rule.converter;

import com.peggy.business.rule.dto.RuleActionDTO;
import com.peggy.business.rule.entity.RuleAction;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

@Mapper(componentModel = "spring")
public interface RuleActionConverter {

	RuleActionConverter INSTANCE = Mappers.getMapper(RuleActionConverter.class);

	RuleActionDTO toDto(RuleAction entity);

	RuleAction toEntity(RuleActionDTO dto);
}
