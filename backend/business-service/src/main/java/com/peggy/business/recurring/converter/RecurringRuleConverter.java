package com.peggy.business.recurring.converter;

import com.peggy.business.recurring.dto.RecurringRuleDTO;
import com.peggy.business.recurring.entity.RecurringRule;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

/**
 * MapStruct converter between {@code RecurringRule} entity and {@code RecurringRuleDTO}.
 */
@Mapper(componentModel = "spring")
public interface RecurringRuleConverter {

	RecurringRuleConverter INSTANCE = Mappers.getMapper(RecurringRuleConverter.class);

	RecurringRuleDTO toDto(RecurringRule entity);

	RecurringRule toEntity(RecurringRuleDTO dto);
}
