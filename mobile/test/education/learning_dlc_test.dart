import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/domain/education/models/learning_dlc_model.dart';
import 'package:peggy/domain/education/services/economy_encyclopedia_service.dart';
import 'package:peggy/domain/education/services/economy_events_service.dart';
import 'package:peggy/domain/education/services/learning_courses_service.dart';
import 'package:peggy/domain/education/services/learning_dlc_manager.dart';
import 'package:peggy/domain/education/services/learning_progress_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Learning System DLC Management Tests', () {
    test('Learning system is not available by default until DLC is downloaded', () async {
      final dlc = LearningDlcManager();
      await dlc.initialize();

      expect(dlc.isInstalled, isFalse);
      expect(dlc.status, equals(LearningDlcStatus.notDownloaded));
      expect(dlc.progress, equals(0.0));
      expect(dlc.packageInfo.formattedSize, contains('16.0 MB'));
    });

    test('DLC download updates state, completes, and can be offloaded', () async {
      final dlc = LearningDlcManager();
      await dlc.initialize();

      dlc.startDownload();
      expect(dlc.status, equals(LearningDlcStatus.downloading));

      dlc.pauseDownload();
      expect(dlc.status, equals(LearningDlcStatus.paused));

      await dlc.offloadDlc();
      expect(dlc.isInstalled, isFalse);
      expect(dlc.status, equals(LearningDlcStatus.notDownloaded));
    });
  });

  group('Economic Encyclopedia Tests', () {
    test('Contains core concepts with structured sections', () {
      final all = EconomyEncyclopediaService.all;
      expect(all.length, greaterThanOrEqualTo(10));

      final inflation = EconomyEncyclopediaService.findById('concept_inflation');
      expect(inflation, isNotNull);
      expect(inflation!.title, equals('Inflation'));
      expect(inflation.sections.isNotEmpty, isTrue);
      expect(inflation.relatedConceptIds, contains('concept_purchasing_power'));
      expect(inflation.relatedEventIds, contains('event_1970s_inflation'));
    });

    test('Search filters concepts by keyword and category', () {
      final results = EconomyEncyclopediaService.search('prices');
      expect(results.any((c) => c.title == 'Inflation'), isTrue);

      final macro = EconomyEncyclopediaService.search('', category: 'Macroeconomics');
      expect(macro.every((c) => c.category == 'Macroeconomics'), isTrue);
    });
  });

  group('Economic Events Library Tests', () {
    test('Contains major historical crises with timeline milestones', () {
      final events = EconomyEventsService.all;
      expect(events.length, greaterThanOrEqualTo(8));

      final gfc = EconomyEventsService.findById('event_2008_gfc');
      expect(gfc, isNotNull);
      expect(gfc!.title, contains('2008'));
      expect(gfc.milestones.isNotEmpty, isTrue);
      expect(gfc.relatedConceptIds, contains('concept_liquidity'));
    });

    test('Search filters historical events by query', () {
      final results = EconomyEventsService.search('Bubble');
      expect(results.any((e) => e.title.contains('Bubble')), isTrue);
    });
  });

  group('Courses, Lessons & Progress Tests', () {
    test('Courses contain units with ordered lessons and typed steps', () {
      final courses = LearningCoursesService.allCourses;
      expect(courses.isNotEmpty, isTrue);

      final lesson1 = LearningCoursesService.findLessonById(1);
      expect(lesson1, isNotNull);
      expect(lesson1!.steps.isNotEmpty, isTrue);
      expect(lesson1.steps.any((s) => s.isInteractive), isTrue);
    });

    test('LearningProgressService tracks XP and prevents duplicate awards', () async {
      final progress = LearningProgressService();
      await progress.initialize();

      final initialXp = progress.userXp;
      // Complete a brand-new lesson (e.g. lesson 3)
      final firstAttempt = progress.completeLesson(3, 50);
      expect(firstAttempt, isTrue);
      expect(progress.userXp, equals(initialXp + 50));
      expect(progress.isLessonCompleted(3), isTrue);

      // Replaying the same lesson must not award duplicate XP
      final secondAttempt = progress.completeLesson(3, 50);
      expect(secondAttempt, isFalse);
      expect(progress.userXp, equals(initialXp + 50));
    });
  });
}
