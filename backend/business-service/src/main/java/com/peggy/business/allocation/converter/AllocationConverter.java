package com.peggy.business.allocation.converter;

import com.peggy.business.allocation.dto.AllocationDTO;
import com.peggy.business.allocation.entity.Allocation;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

@Mapper(componentModel = "spring")
public interface AllocationConverter {

	AllocationConverter INSTANCE = Mappers.getMapper(AllocationConverter.class);

	AllocationDTO toDto(Allocation entity);

	Allocation toEntity(AllocationDTO dto);
}
