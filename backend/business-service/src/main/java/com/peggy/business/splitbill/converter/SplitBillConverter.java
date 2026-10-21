package com.peggy.business.splitbill.converter;

import com.peggy.business.splitbill.dto.SplitBillDTO;
import com.peggy.business.splitbill.entity.SplitBill;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

/**
 * MapStruct converter between {@code SplitBill} entity and {@code SplitBillDTO}.
 */
@Mapper(componentModel = "spring")
public interface SplitBillConverter {

	SplitBillConverter INSTANCE = Mappers.getMapper(SplitBillConverter.class);

	SplitBillDTO toDto(SplitBill entity);

	SplitBill toEntity(SplitBillDTO dto);
}
