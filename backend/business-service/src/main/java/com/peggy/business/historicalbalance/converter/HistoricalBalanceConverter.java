package com.peggy.business.historicalbalance.converter;

import com.peggy.business.historicalbalance.dto.HistoricalBalanceJobDTO;
import com.peggy.business.historicalbalance.dto.OpeningBalanceDTO;
import com.peggy.business.historicalbalance.entity.HistoricalBalanceJob;
import com.peggy.business.historicalbalance.entity.PocketOpeningBalance;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

/**
 * MapStruct converter for historical balance entities and DTOs.
 */
@Mapper(componentModel = "spring")
public interface HistoricalBalanceConverter {

	HistoricalBalanceConverter INSTANCE = Mappers.getMapper(HistoricalBalanceConverter.class);

	OpeningBalanceDTO toDto(PocketOpeningBalance entity);

	PocketOpeningBalance toEntity(OpeningBalanceDTO dto);

	HistoricalBalanceJobDTO toDto(HistoricalBalanceJob entity);
}
