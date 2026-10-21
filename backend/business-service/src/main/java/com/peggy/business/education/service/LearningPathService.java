package com.peggy.business.education.service;

import com.peggy.business.education.dto.LearningLessonDetailDTO;
import com.peggy.business.education.dto.LearningPathDetailDTO;
import com.peggy.business.education.entity.*;
import java.util.List;

public interface LearningPathService {
	List<LearningPathDetailDTO> getAllPathsWithDetails(Long userId, boolean adminView);
	LearningPath createPath(LearningPath path);
	LearningPath updatePath(Long id, LearningPath path);
	void deletePath(Long id);
	void togglePublishPath(Long id);

	LearningUnit createUnit(LearningUnit unit);
	void deleteUnit(Long unitId);

	LearningLesson createLesson(LearningLesson lesson);
	LearningLessonDetailDTO getLessonDetail(Long lessonId, Long userId);
	void deleteLesson(Long lessonId);

	QuizQuestion createQuizQuestion(QuizQuestion question);

	int completeLesson(Long userId, Long lessonId);
}
