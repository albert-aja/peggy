import 'package:flutter/material.dart';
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
        backgroundColor: const Color(0xFF132032),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.stars_rounded, color: Colors.amberAccent, size: 64),
            const SizedBox(height: 12),
            Text(
              'Lesson Completed!',
              style: GoogleFonts.inter(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              wasNewCompletion
                  ? 'Congratulations! You earned +${widget.lesson.xpReward} XP.'
                  : 'Great practice session! Lesson already mastered.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 14, color: Colors.white70),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.tealAccent,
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
                  color: Colors.black87,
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
      backgroundColor: const Color(0xFF0C131F),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white70),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 8,
            backgroundColor: Colors.white12,
            valueColor: const AlwaysStoppedAnimation<Color>(Colors.tealAccent),
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                '${_currentStepIndex + 1}/$totalSteps',
                style: GoogleFonts.inter(color: Colors.white60, fontSize: 13, fontWeight: FontWeight.bold),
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
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Step Content or Question
                  Text(
                    _currentStep.question ?? _currentStep.content,
                    style: GoogleFonts.inter(
                      fontSize: 15.5,
                      color: Colors.white.withValues(alpha: 0.9),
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
                        color: const Color(0xFF14263B),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.tealAccent.withValues(alpha: 0.4)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.lightbulb_outline, color: Colors.tealAccent, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _currentStep.highlightBox!,
                              style: GoogleFonts.inter(
                                fontSize: 13.5,
                                color: Colors.tealAccent.shade100,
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

                      Color borderColor = Colors.white12;
                      Color bgColor = const Color(0xFF131D2A);

                      if (_hasCheckedAnswer) {
                        if (isCorrectOption) {
                          borderColor = Colors.greenAccent;
                          bgColor = Colors.green.withValues(alpha: 0.2);
                        } else if (isSelected) {
                          borderColor = Colors.redAccent;
                          bgColor = Colors.red.withValues(alpha: 0.2);
                        }
                      } else if (isSelected) {
                        borderColor = Colors.tealAccent;
                        bgColor = Colors.tealAccent.withValues(alpha: 0.12);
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
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 14,
                                backgroundColor: isSelected ? Colors.tealAccent : Colors.white12,
                                child: Text(
                                  String.fromCharCode(65 + idx),
                                  style: GoogleFonts.inter(
                                    color: isSelected ? Colors.black87 : Colors.white70,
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
                                    color: Colors.white,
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
                      icon: const Icon(Icons.menu_book, color: Colors.lightBlueAccent, size: 16),
                      label: Text(
                        'Read full concept in Encyclopedia',
                        style: GoogleFonts.inter(color: Colors.lightBlueAccent, fontSize: 12.5),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.lightBlueAccent),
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
                      icon: const Icon(Icons.history_edu, color: Colors.purpleAccent, size: 16),
                      label: Text(
                        'Explore historical event timeline',
                        style: GoogleFonts.inter(color: Colors.purpleAccent, fontSize: 12.5),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.purpleAccent),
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
          color: _isAnswerCorrect ? const Color(0xFF0C2B1C) : const Color(0xFF2E1313),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(
            color: _isAnswerCorrect ? Colors.greenAccent : Colors.redAccent,
            width: 1.5,
          ),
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
                    color: _isAnswerCorrect ? Colors.greenAccent : Colors.redAccent,
                    size: 24,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    _isAnswerCorrect ? 'Excellent! Correct' : 'Not Quite',
                    style: GoogleFonts.inter(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: _isAnswerCorrect ? Colors.greenAccent : Colors.redAccent,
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
                    color: Colors.white.withValues(alpha: 0.9),
                    height: 1.35,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: _nextStep,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isAnswerCorrect ? Colors.greenAccent : Colors.redAccent,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: Text(
                  _currentStepIndex == widget.lesson.steps.length - 1 ? 'Finish Lesson' : 'Continue',
                  style: GoogleFonts.inter(
                    color: Colors.black87,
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
        color: Color(0xFF101926),
        border: Border(top: BorderSide(color: Colors.white10)),
      ),
      child: SafeArea(
        child: ElevatedButton(
          onPressed: _currentStep.isInteractive
              ? (_selectedOptionIndex == null ? null : _checkAnswer)
              : _nextStep,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.tealAccent,
            disabledBackgroundColor: Colors.white12,
            minimumSize: const Size.fromHeight(48),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          child: Text(
            _currentStep.isInteractive
                ? 'Check Answer'
                : (_currentStepIndex == widget.lesson.steps.length - 1 ? 'Finish Lesson' : 'Continue'),
            style: GoogleFonts.inter(
              color: _currentStep.isInteractive && _selectedOptionIndex == null
                  ? Colors.white30
                  : Colors.black87,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
        ),
      ),
    );
  }
}
