package com.peggy.business.config;

import com.baomidou.mybatisplus.core.handlers.MetaObjectHandler;
import org.springframework.stereotype.Component;

import java.time.LocalDateTime;

/**
 * Auto-fills createTime/updateTime/deleted fields declared on {@code BaseEntity}.
 */
@Component
public class MetaObjectHandlerConfig implements MetaObjectHandler {

	@Override
	public void insertFill(org.apache.ibatis.reflection.MetaObject metaObject) {
		strictInsertFill(metaObject, "createTime", LocalDateTime.class, LocalDateTime.now());
		strictInsertFill(metaObject, "updateTime", LocalDateTime.class, LocalDateTime.now());
		strictInsertFill(metaObject, "deleted", Integer.class, 0);
	}

	@Override
	public void updateFill(org.apache.ibatis.reflection.MetaObject metaObject) {
		strictUpdateFill(metaObject, "updateTime", LocalDateTime.class, LocalDateTime.now());
	}
}
