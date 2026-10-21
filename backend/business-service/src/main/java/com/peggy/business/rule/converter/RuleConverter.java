package com.peggy.business.rule.converter;

import com.peggy.business.rule.dto.RuleDTO;
import com.peggy.business.rule.entity.Rule;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

@Mapper(componentModel = "spring")
public interface RuleConverter {

	RuleConverter INSTANCE = Mappers.getMapper(RuleConverter.class);

	RuleDTO toDto(Rule entity);

	Rule toEntity(RuleDTO dto);
}
