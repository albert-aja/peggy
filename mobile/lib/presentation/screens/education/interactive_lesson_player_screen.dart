import 'package:flutter/material.dart';
import 'package:peggy/core/constants/app_theme.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:peggy/domain/education/models/course_model.dart';
import 'package:peggy/domain/education/models/lesson_step_model.dart';
import 'package:peggy/domain/education/services/economy_encyclopedia_service.dart';
import 'package:peggy/domain/education/services/economy_events_service.dart';
import 'package:peggy/domain/education/services/learning_progress_service.dart';
import 'package:peggy/presentation/screens/education/concept_detail_screen.dart';
import 'package:peggy/presentation/screens/education/event_detail_screen.dart';

class InteractiveLessonPlayerScreen extends StatefulWidget {
  final CurriculumLesson lesson;

  const InteractiveLessonPlayerScreen({super.key, required this.lesson});

  @override
  State<InteractiveLessonPlayerScreen> createState() => _InteractiveLessonPlayerScreenState();
}

class _InteractiveLessonPlayerScreenState extends State<InteractiveLessonPlayerScreen> {
  int _currentStepIndex = 0;
  int? _selectedOptionIndex;
  bool _hasCheckedAnswer = false;
  bool _isAnswerCorrect = false;

  LessonStep get _currentStep => widget.lesson.steps[_currentStepIndex];

  void _onSelectOption(int index) {
    if (_hasCheckedAnswer) return;
    setState(() {
      _selectedOptionIndex = index;
    });
  }

  void _checkAnswer() {
    if (_selectedOptionIndex == null || _hasCheckedAnswer) return;
    final isCorrect = _selectedOptionIndex == _currentStep.correctIndex;
    setState(() {
      _hasCheckedAnswer = true;
      _isAnswerCorrect = isCorrect;
    });
  }

  void _nextStep() {
    if (_currentStepIndex < widget.lesson.steps.length - 1) {
      setState(() {
        _currentStepIndex++;
        _selectedOptionIndex = null;
        _hasCheckedAnswer = false;
        _isAnswerCorrect = false;
      });
    } else {
      // Completed entire lesson!
      final awarded = LearningProgressService().completeLesson(
        widget.lesson.id,
        widget.lesson.xpReward,
      );
      _showCompletionDialog(awarded);
    }
  }

  void _showCompletionDialog(bool wasNewCompletion) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.stars_rounded, color: Colors.amber, size: 64),
            const SizedBox(height: 12),
            Text(
              'Lesson Completed!',
              style: GoogleFonts.inter(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              wasNewCompletion
                  ? 'Congratulations! You earned +${widget.lesson.xpReward} XP.'
                  : 'Great practice session! Lesson already mastered.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF475569)),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryNavy,
                minimumSize: const Size.fromHeight(44),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                Navigator.pop(ctx); // pop dialog
                Navigator.pop(context); // pop player back to hub
              },
              child: Text(
                'Continue Learning',
                style: GoogleFonts.inter(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalSteps = widget.lesson.steps.length;
    final progress = (_currentStepIndex + 1) / totalSteps;

    return Scaffold(
      backgroundColor: AppColors.surfaceSoft,
      appBar: AppBar(
        backgroundColor: AppColors.primaryNavy,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 8,
            backgroundColor: Colors.white24,
            valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                '${_currentStepIndex + 1}/$totalSteps',
                style: GoogleFonts.inter(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Step Title
                  Text(
                    _currentStep.title,
                    style: GoogleFonts.inter(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Step Content or Question
                  Text(
                    _currentStep.question ?? _currentStep.content,
                    style: GoogleFonts.inter(
                      fontSize: 15.5,
                      color: const Color(0xFF475569),
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Highlight Box if available
                  if (_currentStep.highlightBox != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 20),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.cardBorder),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.lightbulb_outline, color: AppColors.primaryNavy, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _currentStep.highlightBox!,
                              style: GoogleFonts.inter(
                                fontSize: 13.5,
                                color: const Color(0xFF334155),
                                fontWeight: FontWeight.w500,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Interactive Exercise Options
                  if (_currentStep.isInteractive) ...[
                    ...List.generate(_currentStep.options.length, (idx) {
                      final optionText = _currentStep.options[idx];
                      final isSelected = _selectedOptionIndex == idx;
                      final isCorrectOption = idx == _currentStep.correctIndex;

                      Color borderColor = AppColors.cardBorder;
                      Color bgColor = Colors.white;
                      Color avatarBg = const Color(0xFFF1F5F9);
                      Color avatarFg = const Color(0xFF64748B);
                      Color textColor = const Color(0xFF0F172A);

                      if (_hasCheckedAnswer) {
                        if (isCorrectOption) {
                          borderColor = AppColors.incomeGreen;
                          bgColor = const Color(0xFFECFDF5);
                          avatarBg = AppColors.incomeGreen;
                          avatarFg = Colors.white;
                          textColor = const Color(0xFF065F46);
                        } else if (isSelected) {
                          borderColor = AppColors.expenseRed;
                          bgColor = const Color(0xFFFEF2F2);
                          avatarBg = AppColors.expenseRed;
                          avatarFg = Colors.white;
                          textColor = const Color(0xFF991B1B);
                        }
                      } else if (isSelected) {
                        borderColor = AppColors.primaryNavy;
                        bgColor = AppColors.primaryNavy.withValues(alpha: 0.04);
                        avatarBg = AppColors.primaryNavy;
                        avatarFg = Colors.white;
                        textColor = AppColors.primaryNavy;
                      }

                      return GestureDetector(
                        onTap: () => _onSelectOption(idx),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            color: bgColor,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: borderColor, width: isSelected ? 2 : 1),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.03),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 14,
                                backgroundColor: avatarBg,
                                child: Text(
                                  String.fromCharCode(65 + idx),
                                  style: GoogleFonts.inter(
                                    color: avatarFg,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  optionText,
                                  style: GoogleFonts.inter(
                                    fontSize: 14.5,
                                    color: textColor,
                                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],

                  // Cross-reference links
                  if (_currentStep.linkedConceptId != null) ...[
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () {
                        final concept = EconomyEncyclopediaService.findById(_currentStep.linkedConceptId!);
                        if (concept != null) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => ConceptDetailScreen(concept: concept)),
                          );
                        }
                      },
                      icon: const Icon(Icons.menu_book, color: AppColors.primaryNavy, size: 16),
                      label: Text(
                        'Read full concept in Encyclopedia',
                        style: GoogleFonts.inter(color: AppColors.primaryNavy, fontSize: 12.5),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: AppColors.primaryNavy.withValues(alpha: 0.4)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ],

                  if (_currentStep.linkedEventId != null) ...[
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () {
                        final event = EconomyEventsService.findById(_currentStep.linkedEventId!);
                        if (event != null) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => EventDetailScreen(event: event)),
                          );
                        }
                      },
                      icon: Icon(Icons.history_edu, color: Colors.purple.shade700, size: 16),
                      label: Text(
                        'Explore historical event timeline',
                        style: GoogleFonts.inter(color: Colors.purple.shade700, fontSize: 12.5),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: Colors.purple.shade300),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // Bottom Action / Feedback Drawer
          _buildBottomActionDrawer(),
        ],
      ),
    );
  }

  Widget _buildBottomActionDrawer() {
    if (_hasCheckedAnswer) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: _isAnswerCorrect ? const Color(0xFFECFDF5) : const Color(0xFFFEF2F2),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(
            color: _isAnswerCorrect ? AppColors.incomeGreen : AppColors.expenseRed,
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    _isAnswerCorrect ? Icons.check_circle : Icons.cancel,
                    color: _isAnswerCorrect ? AppColors.incomeGreen : AppColors.expenseRed,
                    size: 24,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    _isAnswerCorrect ? 'Excellent! Correct' : 'Not Quite',
                    style: GoogleFonts.inter(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: _isAnswerCorrect ? const Color(0xFF065F46) : const Color(0xFF991B1B),
                    ),
                  ),
                ],
              ),
              if (_currentStep.explanation != null) ...[
                const SizedBox(height: 8),
                Text(
                  _currentStep.explanation!,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: const Color(0xFF334155),
                    height: 1.35,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: _nextStep,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isAnswerCorrect ? AppColors.incomeGreen : AppColors.expenseRed,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
                child: Text(
                  _currentStepIndex == widget.lesson.steps.length - 1 ? 'Finish Lesson' : 'Continue',
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.cardBorder)),
      ),
      child: SafeArea(
        child: ElevatedButton(
          onPressed: _currentStep.isInteractive
              ? (_selectedOptionIndex == null ? null : _checkAnswer)
              : _nextStep,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryNavy,
            disabledBackgroundColor: const Color(0xFFE2E8F0),
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(48),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            elevation: 0,
          ),
          child: Text(
            _currentStep.isInteractive
                ? 'Check Answer'
                : (_currentStepIndex == widget.lesson.steps.length - 1 ? 'Finish Lesson' : 'Continue'),
            style: GoogleFonts.inter(
              color: _currentStep.isInteractive && _selectedOptionIndex == null
                  ? const Color(0xFF94A3B8)
                  : Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
        ),
      ),
    );
  }
}