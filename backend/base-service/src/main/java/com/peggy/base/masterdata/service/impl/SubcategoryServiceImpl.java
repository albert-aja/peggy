package com.peggy.base.masterdata.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.base.masterdata.entity.Subcategory;
import com.peggy.base.masterdata.mapper.SubcategoryMapper;
import com.peggy.base.masterdata.service.SubcategoryService;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
public class SubcategoryServiceImpl extends ServiceImpl<SubcategoryMapper, Subcategory> implements SubcategoryService {

	@Override
	public List<Subcategory> listByCategoryId(Long categoryId) {
		return lambdaQuery().eq(Subcategory::getCategoryId, categoryId).list();
	}
}
