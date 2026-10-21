package com.peggy.business.budget.converter;

import com.peggy.business.budget.dto.BudgetDTO;
import com.peggy.business.budget.entity.Budget;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

/**
 * MapStruct converter between {@code Budget} entity and {@code BudgetDTO}.
 */
@Mapper(componentModel = "spring")
public interface BudgetConverter {

	BudgetConverter INSTANCE = Mappers.getMapper(BudgetConverter.class);

	BudgetDTO toDto(Budget entity);

	Budget toEntity(BudgetDTO dto);
}
