package com.peggy.business.recurring.converter;

import com.peggy.business.recurring.dto.ReminderDTO;
import com.peggy.business.recurring.entity.Reminder;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

@Mapper(componentModel = "spring")
public interface ReminderConverter {

	ReminderConverter INSTANCE = Mappers.getMapper(ReminderConverter.class);

	ReminderDTO toDto(Reminder entity);

	Reminder toEntity(ReminderDTO dto);
}
