package com.peggy.business.notification.converter;

import com.peggy.business.notification.dto.NotificationDTO;
import com.peggy.business.notification.entity.Notification;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;

/**
 * MapStruct converter between {@code Notification} entity and {@code NotificationDTO}.
 */
@Mapper(componentModel = "spring")
public interface NotificationConverter {

	NotificationConverter INSTANCE = Mappers.getMapper(NotificationConverter.class);

	NotificationDTO toDto(Notification entity);

	Notification toEntity(NotificationDTO dto);
}
