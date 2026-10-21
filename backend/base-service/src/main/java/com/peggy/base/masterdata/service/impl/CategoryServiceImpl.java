package com.peggy.base.masterdata.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.base.masterdata.entity.Category;
import com.peggy.base.masterdata.mapper.CategoryMapper;
import com.peggy.base.masterdata.service.CategoryService;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
public class CategoryServiceImpl extends ServiceImpl<CategoryMapper, Category> implements CategoryService {

	@Override
	public List<Category> listByType(String type) {
		return lambdaQuery().eq(Category::getType, type).list();
	}
}
