import 'package:flutter/material.dart';
import 'package:peggy/domain/education/models/lesson_step_model.dart';

class CurriculumLesson {
  final int id;
  final String slug;
  final int unitId;
  final int lessonOrder;
  final String title;
  final String summary;
  final int xpReward;
  final String type; // 'lesson', 'quiz', 'checkpoint'
  final List<LessonStep> steps;
  final List<String> associatedConceptIds;
  final List<String> associatedEventIds;

  const CurriculumLesson({
    required this.id,
    required this.slug,
    required this.unitId,
    required this.lessonOrder,
    required this.title,
    required this.summary,
    required this.xpReward,
    required this.type,
    required this.steps,
    this.associatedConceptIds = const [],
    this.associatedEventIds = const [],
  });
}

class CurriculumUnit {
  final int id;
  final int pathId;
  final int unitOrder;
  final String title;
  final String description;
  final Color themeColor;
  final List<CurriculumLesson> lessons;

  const CurriculumUnit({
    required this.id,
    required this.pathId,
    required this.unitOrder,
    required this.title,
    required this.description,
    required this.themeColor,
    required this.lessons,
  });

  int get totalXp => lessons.fold(0, (acc, l) => acc + l.xpReward);
}

class CurriculumCourse {
  final int id;
  final String slug;
  final String title;
  final String description;
  final String difficultyLevel; // 'Beginner', 'Intermediate', 'Advanced'
  final IconData icon;
  final List<CurriculumUnit> units;

  const CurriculumCourse({
    required this.id,
    required this.slug,
    required this.title,
    required this.description,
    required this.difficultyLevel,
    required this.icon,
    required this.units,
  });

  int get totalLessons => units.fold(0, (acc, u) => acc + u.lessons.length);
  int get totalXp => units.fold(0, (acc, u) => acc + u.totalXp);
}
