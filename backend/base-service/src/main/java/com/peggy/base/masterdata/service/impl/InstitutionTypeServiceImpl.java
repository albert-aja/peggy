package com.peggy.base.masterdata.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.base.masterdata.entity.InstitutionType;
import com.peggy.base.masterdata.mapper.InstitutionTypeMapper;
import com.peggy.base.masterdata.service.InstitutionTypeService;
import org.springframework.stereotype.Service;

@Service
public class InstitutionTypeServiceImpl extends ServiceImpl<InstitutionTypeMapper, InstitutionType> implements InstitutionTypeService {
}
