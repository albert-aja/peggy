package com.peggy.business.transaction.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.business.transaction.entity.Tag;
import com.peggy.business.transaction.mapper.TagMapper;
import com.peggy.business.transaction.service.TagService;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
public class TagServiceImpl extends ServiceImpl<TagMapper, Tag> implements TagService {

	@Override
	public List<Tag> listByUserId(Long userId) {
		return lambdaQuery().eq(Tag::getUserId, userId).list();
	}
}
