package com.peggy.base.masterdata.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.base.masterdata.entity.Subcategory;

import java.util.List;

public interface SubcategoryService extends IService<Subcategory> {

	List<Subcategory> listByCategoryId(Long categoryId);
}
