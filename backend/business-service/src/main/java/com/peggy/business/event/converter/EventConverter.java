package com.peggy.business.event.converter;

import com.peggy.business.event.dto.EventDTO;
import com.peggy.business.event.entity.Event;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

@Mapper(componentModel = "spring")
public interface EventConverter {

	EventConverter INSTANCE = Mappers.getMapper(EventConverter.class);

	EventDTO toDto(Event entity);

	Event toEntity(EventDTO dto);
}
