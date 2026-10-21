package com.peggy.business.education.controller;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.peggy.business.education.dto.LearningLessonDetailDTO;
import com.peggy.business.education.dto.LearningPathDetailDTO;
import com.peggy.business.education.entity.EducationArticle;
import com.peggy.business.education.service.EducationArticleService;
import com.peggy.business.education.service.LearningPathService;
import com.peggy.shared.dto.BaseResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.HashMap;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/education")
@RequiredArgsConstructor
public class EducationController {

	private final EducationArticleService articleService;
	private final LearningPathService learningPathService;

	@GetMapping("/articles")
	public BaseResponse<List<EducationArticle>> getArticles(@RequestParam(required = false) String category) {
		LambdaQueryWrapper<EducationArticle> q = new LambdaQueryWrapper<>();
		if (category != null && !category.isBlank()) {
			q.eq(EducationArticle::getCategory, category);
		}
		return BaseResponse.ok(articleService.list(q));
	}

	@GetMapping("/paths")
	public BaseResponse<List<LearningPathDetailDTO>> getLearningPaths(
			@RequestHeader(value = "X-User-Id", required = false) Long userId) {
		return BaseResponse.ok(learningPathService.getAllPathsWithDetails(userId, false));
	}

	@GetMapping("/lessons/{id}")
	public BaseResponse<LearningLessonDetailDTO> getLessonDetail(
			@RequestHeader(value = "X-User-Id", required = false) Long userId,
			@PathVariable Long id) {
		return BaseResponse.ok(learningPathService.getLessonDetail(id, userId));
	}

	@PostMapping("/lessons/{id}/complete")
	public BaseResponse<Map<String, Object>> completeLesson(
			@RequestHeader("X-User-Id") Long userId,
			@PathVariable Long id) {
		int earnedXp = learningPathService.completeLesson(userId, id);
		Map<String, Object> resp = new HashMap<>();
		resp.put("earnedXp", earnedXp);
		resp.put("status", "COMPLETED");
		return BaseResponse.ok(resp);
	}
}
