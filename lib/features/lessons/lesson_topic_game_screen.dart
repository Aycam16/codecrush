import 'dart:math';

import 'package:flutter/material.dart';

import '../../app/database/course.dart';
import '../../app/database/database_helper.dart';
import '../../app/database/player_progress.dart';
import '../../app/database/question.dart';
import '../../app/theme/app_colors.dart';

class LessonTopicGameScreen extends StatefulWidget {
  const LessonTopicGameScreen({
    super.key,
    required this.content,
    required this.courseTitle,
  });

  final CourseContent content;
  final String courseTitle;

  @override
  State<LessonTopicGameScreen> createState() => _LessonTopicGameScreenState();
}

class _LessonTopicGameScreenState extends State<LessonTopicGameScreen> {
  List<Question> _questions = [];
  bool _isLoading = true;
  int _currentQuestionIndex = 0;
  String? _selectedAnswer;
  bool _showResult = false;
  int _correctCount = 0;

  @override
  void initState() {
    super.initState();
    _loadQuestions();
  }

  Future<void> _loadQuestions() async {
    final questions = await DatabaseHelper.instance
        .getQuestionsForContent(widget.content.id!);
    final shuffledQuestions = List<Question>.from(questions)..shuffle(Random());

    setState(() {
      _questions = shuffledQuestions
          .map((question) => Question(
                id: question.id,
                contentId: question.contentId,
                questionText: question.questionText,
                correctAnswer: question.correctAnswer,
                options: List<String>.from(question.options)..shuffle(Random()),
              ))
          .toList();
      _isLoading = false;
    });
  }

  void _selectAnswer(String answer) {
    if (_showResult) return;
    setState(() {
      _selectedAnswer = answer;
      _showResult = true;
      if (answer == _questions[_currentQuestionIndex].correctAnswer) {
        _correctCount++;
      }
    });
  }

  void _nextQuestion() {
    if (_currentQuestionIndex < _questions.length - 1) {
      setState(() {
        _currentQuestionIndex++;
        _selectedAnswer = null;
        _showResult = false;
      });
    } else {
      _showCompletionDialog();
    }
  }

  Future<void> _saveLessonProgress(int percentage) async {
    final lessonId = 'lesson_${widget.content.id}';
    final existing = await DatabaseHelper.instance.getProgress(lessonId);
    if (existing == null || percentage > existing.score) {
      await DatabaseHelper.instance.insertOrUpdateProgress(
        PlayerProgress(
          lessonId: lessonId,
          score: percentage,
          isCompleted: true,
          updatedAt: DateTime.now(),
        ),
      );
    }
  }

  Future<void> _showCompletionDialog() async {
    final percentage = ((_correctCount / _questions.length) * 100).round();
    await _saveLessonProgress(percentage);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.darkSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Quiz Complete!',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Score: $_correctCount/${_questions.length}',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: AppColors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '$percentage%',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      appBar: AppBar(
        backgroundColor: AppColors.darkSurface,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.courseTitle, style: Theme.of(context).textTheme.bodySmall),
            Text(widget.content.title, style: Theme.of(context).textTheme.titleMedium),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _questions.isEmpty
              ? Center(
                  child: Text(
                    'No questions available for this topic.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                )
              : SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Progress indicator
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: (_currentQuestionIndex + 1) / _questions.length,
                            minHeight: 8,
                            backgroundColor: AppColors.darkSurface,
                            valueColor: AlwaysStoppedAnimation(
                              Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Question ${_currentQuestionIndex + 1}/${_questions.length}',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.white50,
                          ),
                        ),
                        const SizedBox(height: 24),
                        // Question
                        Text(
                          _questions[_currentQuestionIndex].questionText,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: AppColors.white,
                          ),
                        ),
                        const SizedBox(height: 24),
                        // Options
                        ..._questions[_currentQuestionIndex].options.asMap().entries.map(
                          (entry) {
                            final index = entry.key;
                            final option = entry.value;
                            final isSelected = _selectedAnswer == option;
                            final isCorrect = option ==
                                _questions[_currentQuestionIndex].correctAnswer;
                            final showCorrect = _showResult && isCorrect;
                            final showWrong = _showResult && isSelected && !isCorrect;

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: GestureDetector(
                                onTap: () => _selectAnswer(option),
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: showCorrect
                                        ? Colors.green.shade900
                                        : showWrong
                                            ? Colors.red.shade900
                                            : isSelected
                                                ? Theme.of(context)
                                                    .colorScheme
                                                    .primary
                                                : AppColors.darkSurface,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: showCorrect
                                          ? Colors.green
                                          : showWrong
                                              ? Colors.red
                                              : isSelected
                                                  ? Theme.of(context)
                                                      .colorScheme
                                                      .primary
                                                  : Colors.transparent,
                                      width: 2,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          option,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodyMedium
                                              ?.copyWith(
                                                color: AppColors.white,
                                              ),
                                        ),
                                      ),
                                      if (showCorrect)
                                        const Icon(Icons.check, color: Colors.green)
                                      else if (showWrong)
                                        const Icon(Icons.close, color: Colors.red),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 24),
                        // Next button
                        if (_showResult)
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: _nextQuestion,
                              style: ElevatedButton.styleFrom(
                                backgroundColor:
                                    Theme.of(context).colorScheme.primary,
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text(
                                _currentQuestionIndex == _questions.length - 1
                                    ? 'Finish'
                                    : 'Next Question',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(
                                      color: AppColors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
    );
  }
}
