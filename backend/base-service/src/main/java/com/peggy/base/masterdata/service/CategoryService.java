package com.peggy.base.masterdata.service;

import com.baomidou.mybatisplus.extension.service.IService;
import com.peggy.base.masterdata.entity.Category;

import java.util.List;

public interface CategoryService extends IService<Category> {

	List<Category> listByType(String type);
}
