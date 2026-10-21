package com.peggy.business.education.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.peggy.business.education.dto.*;
import com.peggy.business.education.entity.*;
import com.peggy.business.education.mapper.*;
import com.peggy.business.education.service.LearningPathService;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.stream.Collectors;

@Service
@RequiredArgsConstructor
public class LearningPathServiceImpl implements LearningPathService {

	private final LearningPathMapper pathMapper;
	private final LearningUnitMapper unitMapper;
	private final LearningLessonMapper lessonMapper;
	private final QuizQuestionMapper quizMapper;
	private final UserLearningProgressMapper progressMapper;

	@Override
	public List<LearningPathDetailDTO> getAllPathsWithDetails(Long userId, boolean adminView) {
		LambdaQueryWrapper<LearningPath> pathQuery = new LambdaQueryWrapper<LearningPath>()
				.orderByAsc(LearningPath::getSortOrder);
		if (!adminView) {
			pathQuery.eq(LearningPath::getIsPublished, true);
		}
		List<LearningPath> paths = pathMapper.selectList(pathQuery);
		if (paths.isEmpty()) {
			return new ArrayList<>();
		}

		// User completed lessons
		Set<Long> completedLessonIds = Set.of();
		if (userId != null) {
			List<UserLearningProgress> progressList = progressMapper.selectList(
					new LambdaQueryWrapper<UserLearningProgress>()
							.eq(UserLearningProgress::getUserId, userId)
							.eq(UserLearningProgress::getIsCompleted, true)
			);
			completedLessonIds = progressList.stream()
					.map(UserLearningProgress::getLessonId)
					.collect(Collectors.toSet());
		}

		List<LearningPathDetailDTO> result = new ArrayList<>();
		for (LearningPath path : paths) {
			LearningPathDetailDTO pathDto = new LearningPathDetailDTO();
			pathDto.setId(path.getId());
			pathDto.setTitle(path.getTitle());
			pathDto.setDescription(path.getDescription());
			pathDto.setIcon(path.getIcon());
			pathDto.setDifficultyLevel(path.getDifficultyLevel());
			pathDto.setSortOrder(path.getSortOrder());
			pathDto.setIsPublished(path.getIsPublished());
			pathDto.setTotalXp(path.getTotalXp());

			List<LearningUnit> units = unitMapper.selectList(
					new LambdaQueryWrapper<LearningUnit>()
							.eq(LearningUnit::getPathId, path.getId())
							.orderByAsc(LearningUnit::getUnitOrder)
			);

			List<LearningUnitDetailDTO> unitDtos = new ArrayList<>();
			for (LearningUnit unit : units) {
				LearningUnitDetailDTO unitDto = new LearningUnitDetailDTO();
				unitDto.setId(unit.getId());
				unitDto.setPathId(unit.getPathId());
				unitDto.setUnitOrder(unit.getUnitOrder());
				unitDto.setTitle(unit.getTitle());
				unitDto.setDescription(unit.getDescription());
				unitDto.setTotalXp(unit.getTotalXp());

				List<LearningLesson> lessons = lessonMapper.selectList(
						new LambdaQueryWrapper<LearningLesson>()
								.eq(LearningLesson::getUnitId, unit.getId())
								.orderByAsc(LearningLesson::getLessonOrder)
				);

				List<LearningLessonDetailDTO> lessonDtos = new ArrayList<>();
				for (LearningLesson lesson : lessons) {
					LearningLessonDetailDTO lDto = new LearningLessonDetailDTO();
					lDto.setId(lesson.getId());
					lDto.setUnitId(lesson.getUnitId());
					lDto.setLessonOrder(lesson.getLessonOrder());
					lDto.setTitle(lesson.getTitle());
					lDto.setSummary(lesson.getSummary());
					lDto.setContent(lesson.getContent());
					lDto.setXpReward(lesson.getXpReward());
					lDto.setType(lesson.getType());
					lDto.setIsCompleted(completedLessonIds.contains(lesson.getId()));
					lessonDtos.add(lDto);
				}
				unitDto.setLessons(lessonDtos);
				unitDtos.add(unitDto);
			}
			pathDto.setUnits(unitDtos);
			result.add(pathDto);
		}
		return result;
	}

	@Override
	public LearningPath createPath(LearningPath path) {
		if (path.getIsPublished() == null) path.setIsPublished(false);
		if (path.getTotalXp() == null) path.setTotalXp(0);
		pathMapper.insert(path);
		return path;
	}

	@Override
	public LearningPath updatePath(Long id, LearningPath path) {
		path.setId(id);
		pathMapper.updateById(path);
		return pathMapper.selectById(id);
	}

	@Override
	public void deletePath(Long id) {
		pathMapper.deleteById(id);
	}

	@Override
	public void togglePublishPath(Long id) {
		LearningPath path = pathMapper.selectById(id);
		if (path != null) {
			path.setIsPublished(!Boolean.TRUE.equals(path.getIsPublished()));
			pathMapper.updateById(path);
		}
	}

	@Override
	public LearningUnit createUnit(LearningUnit unit) {
		unitMapper.insert(unit);
		return unit;
	}

	@Override
	public void deleteUnit(Long unitId) {
		unitMapper.deleteById(unitId);
	}

	@Override
	public LearningLesson createLesson(LearningLesson lesson) {
		lessonMapper.insert(lesson);
		return lesson;
	}

	@Override
	public LearningLessonDetailDTO getLessonDetail(Long lessonId, Long userId) {
		LearningLesson lesson = lessonMapper.selectById(lessonId);
		if (lesson == null) return null;

		LearningLessonDetailDTO dto = new LearningLessonDetailDTO();
		dto.setId(lesson.getId());
		dto.setUnitId(lesson.getUnitId());
		dto.setLessonOrder(lesson.getLessonOrder());
		dto.setTitle(lesson.getTitle());
		dto.setSummary(lesson.getSummary());
		dto.setContent(lesson.getContent());
		dto.setXpReward(lesson.getXpReward());
		dto.setType(lesson.getType());

		if (userId != null) {
			Long count = progressMapper.selectCount(
					new LambdaQueryWrapper<UserLearningProgress>()
							.eq(UserLearningProgress::getUserId, userId)
							.eq(UserLearningProgress::getLessonId, lessonId)
							.eq(UserLearningProgress::getIsCompleted, true)
			);
			dto.setIsCompleted(count > 0);
		}

		List<QuizQuestion> questions = quizMapper.selectList(
				new LambdaQueryWrapper<QuizQuestion>()
						.eq(QuizQuestion::getLessonId, lessonId)
						.orderByAsc(QuizQuestion::getQuestionOrder)
		);
		List<QuizQuestionDTO> qDtos = questions.stream().map(q -> {
			QuizQuestionDTO qDto = new QuizQuestionDTO();
			qDto.setId(q.getId());
			qDto.setLessonId(q.getLessonId());
			qDto.setQuestionOrder(q.getQuestionOrder());
			qDto.setQuestion(q.getQuestion());
			qDto.setOptionsJson(q.getOptionsJson());
			qDto.setCorrectIndex(q.getCorrectIndex());
			qDto.setExplanation(q.getExplanation());
			return qDto;
		}).collect(Collectors.toList());
		dto.setQuestions(qDtos);

		return dto;
	}

	@Override
	public void deleteLesson(Long lessonId) {
		lessonMapper.deleteById(lessonId);
	}

	@Override
	public QuizQuestion createQuizQuestion(QuizQuestion question) {
		quizMapper.insert(question);
		return question;
	}

	@Override
	@Transactional
	public int completeLesson(Long userId, Long lessonId) {
		LearningLesson lesson = lessonMapper.selectById(lessonId);
		if (lesson == null) return 0;

		UserLearningProgress existing = progressMapper.selectOne(
				new LambdaQueryWrapper<UserLearningProgress>()
						.eq(UserLearningProgress::getUserId, userId)
						.eq(UserLearningProgress::getLessonId, lessonId)
		);

		int xp = lesson.getXpReward() != null ? lesson.getXpReward() : 25;
		if (existing == null) {
			UserLearningProgress prog = new UserLearningProgress();
			prog.setUserId(userId);
			prog.setLessonId(lessonId);
			prog.setEarnedXp(xp);
			prog.setIsCompleted(true);
			prog.setCompletedAt(LocalDateTime.now());
			progressMapper.insert(prog);
		}
		return xp;
	}
}
