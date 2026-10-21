package com.peggy.business.education.service.impl;

import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import com.peggy.business.education.entity.EducationArticle;
import com.peggy.business.education.mapper.EducationArticleMapper;
import com.peggy.business.education.service.EducationArticleService;
import org.springframework.stereotype.Service;

@Service
public class EducationArticleServiceImpl extends ServiceImpl<EducationArticleMapper, EducationArticle> implements EducationArticleService {}
