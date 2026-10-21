package com.peggy.business.education.controller;

import com.peggy.business.education.dto.LearningPathDetailDTO;
import com.peggy.business.education.entity.*;
import com.peggy.business.education.service.LearningPathService;
import com.peggy.shared.dto.BaseResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/v1/admin/education")
@RequiredArgsConstructor
public class AdminEducationController {

	private final LearningPathService learningPathService;

	@GetMapping("/paths")
	public BaseResponse<List<LearningPathDetailDTO>> getPaths() {
		return BaseResponse.ok(learningPathService.getAllPathsWithDetails(null, true));
	}

	@PostMapping("/paths")
	public BaseResponse<LearningPath> createPath(@RequestBody LearningPath path) {
		return BaseResponse.ok(learningPathService.createPath(path));
	}

	@PutMapping("/paths/{id}")
	public BaseResponse<LearningPath> updatePath(@PathVariable Long id, @RequestBody LearningPath path) {
		return BaseResponse.ok(learningPathService.updatePath(id, path));
	}

	@DeleteMapping("/paths/{id}")
	public BaseResponse<Void> deletePath(@PathVariable Long id) {
		learningPathService.deletePath(id);
		return BaseResponse.ok(null);
	}

	@PostMapping("/paths/{id}/publish")
	public BaseResponse<Void> togglePublish(@PathVariable Long id) {
		learningPathService.togglePublishPath(id);
		return BaseResponse.ok(null);
	}

	@PostMapping("/units")
	public BaseResponse<LearningUnit> createUnit(@RequestBody LearningUnit unit) {
		return BaseResponse.ok(learningPathService.createUnit(unit));
	}

	@DeleteMapping("/units/{id}")
	public BaseResponse<Void> deleteUnit(@PathVariable Long id) {
		learningPathService.deleteUnit(id);
		return BaseResponse.ok(null);
	}

	@PostMapping("/lessons")
	public BaseResponse<LearningLesson> createLesson(@RequestBody LearningLesson lesson) {
		return BaseResponse.ok(learningPathService.createLesson(lesson));
	}

	@DeleteMapping("/lessons/{id}")
	public BaseResponse<Void> deleteLesson(@PathVariable Long id) {
		learningPathService.deleteLesson(id);
		return BaseResponse.ok(null);
	}

	@PostMapping("/quizzes")
	public BaseResponse<QuizQuestion> createQuizQuestion(@RequestBody QuizQuestion question) {
		return BaseResponse.ok(learningPathService.createQuizQuestion(question));
	}
}
