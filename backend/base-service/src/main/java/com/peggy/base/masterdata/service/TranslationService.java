package com.peggy.base.masterdata.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.base.masterdata.entity.Translation;

public interface TranslationService extends IService<Translation> {

	Translation findValue(String entityType, Long entityId, String field, String languageCode);
}
