package com.peggy.base.masterdata.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.base.masterdata.entity.Institution;
import com.peggy.base.masterdata.mapper.InstitutionMapper;
import com.peggy.base.masterdata.service.InstitutionService;
import org.springframework.stereotype.Service;

@Service
public class InstitutionServiceImpl extends ServiceImpl<InstitutionMapper, Institution> implements InstitutionService {
}
