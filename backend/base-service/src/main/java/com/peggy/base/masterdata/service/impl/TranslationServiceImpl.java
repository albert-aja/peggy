package com.peggy.base.masterdata.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.base.masterdata.entity.Translation;
import com.peggy.base.masterdata.mapper.TranslationMapper;
import com.peggy.base.masterdata.service.TranslationService;
import org.springframework.stereotype.Service;

@Service
public class TranslationServiceImpl extends ServiceImpl<TranslationMapper, Translation> implements TranslationService {

	@Override
	public Translation findValue(String entityType, Long entityId, String field, String languageCode) {
		return lambdaQuery()
				.eq(Translation::getEntityType, entityType)
				.eq(Translation::getEntityId, entityId)
				.eq(Translation::getField, field)
				.eq(Translation::getLanguageCode, languageCode)
				.one();
	}
}
