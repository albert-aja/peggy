package com.peggy.business.transaction.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.business.transaction.entity.Tag;

import java.util.List;

public interface TagService extends IService<Tag> {

	List<Tag> listByUserId(Long userId);
}
