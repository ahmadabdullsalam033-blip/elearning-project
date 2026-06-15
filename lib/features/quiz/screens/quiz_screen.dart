import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/theme/app_colors.dart';

class QuizScreen extends StatefulWidget {
  final String courseId;
  final String lessonId;
  const QuizScreen({
    super.key,
    required this.courseId,
    required this.lessonId,
  });

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  List<Map<String, dynamic>> _questions = [];
  Map<int, int> _selectedAnswers = {};
  bool _isSubmitted = false;
  bool _isLoading = true;
  int _score = 0;
  int _currentQuestion = 0;

  @override
  void initState() {
    super.initState();
    _loadQuiz();
  }

  Future<void> _loadQuiz() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('courses')
          .doc(widget.courseId)
          .collection('lessons')
          .doc(widget.lessonId)
          .collection('quiz')
          .orderBy('order')
          .get();
      setState(() {
        _questions =
            snapshot.docs.map((d) => d.data()).toList();
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _submitQuiz() async {
    int correct = 0;
    for (int i = 0; i < _questions.length; i++) {
      final q = _questions[i];
      final correctIndex = q['correctAnswer'] as int;
      if (_selectedAnswers[i] == correctIndex) correct++;
    }
    setState(() {
      _score = correct;
      _isSubmitted = true;
    });

    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await FirebaseFirestore.instance
          .collection('enrollments')
          .doc(user.uid)
          .collection('courses')
          .doc(widget.courseId)
          .set({
        'quizScores': {
          widget.lessonId: {
            'score': correct,
            'total': _questions.length,
            'percentage':
                (correct / _questions.length * 100).round(),
            'completedAt': FieldValue.serverTimestamp(),
          }
        }
      }, SetOptions(merge: true));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
          child: CircularProgressIndicator());
    }

    if (_questions.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.quiz_outlined,
                size: 80, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            const Text('هیچ پرسیارێک نییە',
                style: TextStyle(
                    fontSize: 16, color: Colors.grey)),
          ],
        ),
      );
    }

    if (_isSubmitted) return _buildResults();
    return _buildQuiz();
  }

  Widget _buildQuiz() {
    final q = _questions[_currentQuestion];
    final options = List<String>.from(q['options'] ?? []);
    final optImgs = List<dynamic>.from(q['optionImages'] ?? []);
    final progress =
        (_currentQuestion + 1) / _questions.length;
    final isLast =
        _currentQuestion == _questions.length - 1;

    return Column(
      children: [
        // Progress
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                mainAxisAlignment:
                    MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'پرسیار ${_currentQuestion + 1} لە ${_questions.length}',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold),
                  ),
                  Text(
                    '${(progress * 100).round()}%',
                    style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: progress,
                  backgroundColor: Colors.grey.shade200,
                  valueColor:
                      const AlwaysStoppedAnimation(
                          AppColors.primary),
                  minHeight: 8,
                ),
              ),
            ],
          ),
        ),

        // Question
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        AppColors.primaryDeep,
                        AppColors.primaryDark,
                      ],
                    ),
                    borderRadius:
                        BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary
                            .withOpacity(0.3),
                        blurRadius: 15,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding:
                            const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white
                              .withOpacity(0.2),
                          borderRadius:
                              BorderRadius.circular(10),
                        ),
                        child: Text(
                          'پرسیار ${_currentQuestion + 1}',
                          style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        q['question'] as String? ?? '',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          height: 1.4,
                        ),
                      ),
                      if ((q['questionImage'] ?? '').isNotEmpty) ...[
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.memory(
                            base64Decode(q['questionImage']),
                            fit: BoxFit.contain,
                            height: 160,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                const Text('وەڵامەکان:',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 12),

                ...options.asMap().entries.map((entry) {
                  final index = entry.key;
                  final option = entry.value;
                  final isSelected =
                      _selectedAnswers[
                              _currentQuestion] ==
                          index;

                  return GestureDetector(
                    onTap: () => setState(() {
                      _selectedAnswers[
                          _currentQuestion] = index;
                    }),
                    child: AnimatedContainer(
                      duration: const Duration(
                          milliseconds: 200),
                      margin: const EdgeInsets.only(
                          bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primary
                            : Colors.white,
                        borderRadius:
                            BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.primary
                              : Colors.grey.shade200,
                          width: isSelected ? 2 : 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: isSelected
                                ? AppColors.primary
                                    .withOpacity(0.3)
                                : Colors.black
                                    .withOpacity(0.05),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 32, height: 32,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isSelected
                                  ? Colors.white
                                      .withOpacity(0.2)
                                  : AppColors.primary
                                      .withOpacity(0.1),
                            ),
                            child: Center(
                              child: Text(
                                String.fromCharCode(
                                    65 + index),
                                style: TextStyle(
                                  fontWeight:
                                      FontWeight.bold,
                                  color: isSelected
                                      ? Colors.white
                                      : AppColors.primary,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (option.isNotEmpty) Text(
                                  option,
                                  style: TextStyle(
                                    color: isSelected ? Colors.white : Colors.black87,
                                    fontSize: 15,
                                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                  ),
                                ),
                                if (optImgs.length > index && (optImgs[index] as String).isNotEmpty) ...[
                                  if (option.isNotEmpty) const SizedBox(height: 6),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Image.memory(
                                      base64Decode(optImgs[index] as String),
                                      height: 80, fit: BoxFit.contain)),
                                ],
                              ],
                            ),
                          ),
                          if (isSelected)
                            const Icon(Icons.check_circle, color: Colors.white, size: 20),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        ),

        // Navigation
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              if (_currentQuestion > 0)
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(
                        Icons.arrow_forward),
                    label: const Text('پێشوو'),
                    onPressed: () => setState(
                        () => _currentQuestion--),
                  ),
                ),
              if (_currentQuestion > 0)
                const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  icon: Icon(
                    isLast
                        ? Icons.check
                        : Icons.arrow_back,
                  ),
                  label: Text(
                    isLast ? 'تەواوکردن' : 'داهاتوو',
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold),
                  ),
                  onPressed:
                      _selectedAnswers[
                                  _currentQuestion] ==
                              null
                          ? null
                          : () {
                              if (!isLast) {
                                setState(() =>
                                    _currentQuestion++);
                              } else {
                                _submitQuiz();
                              }
                            },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildResults() {
    final percentage =
        (_score / _questions.length * 100).round();
    final isPassed = percentage >= 60;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const SizedBox(height: 20),
          Container(
            width: 160, height: 160,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: isPassed
                    ? [
                        AppColors.success,
                        AppColors.success.withOpacity(0.7)
                      ]
                    : [
                        AppColors.error,
                        AppColors.error.withOpacity(0.7)
                      ],
              ),
              boxShadow: [
                BoxShadow(
                  color: (isPassed
                          ? AppColors.success
                          : AppColors.error)
                      .withOpacity(0.4),
                  blurRadius: 30,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment:
                  MainAxisAlignment.center,
              children: [
                Text(
                  '$percentage%',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 42,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '$_score / ${_questions.length}',
                  style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 16),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          Text(
            isPassed
                ? '🎉 پیرۆزبێت! دەرچووی!'
                : '😔 ناکامبوویت، دووبارە هەوڵبدەرەوە',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: isPassed
                  ? AppColors.success
                  : AppColors.error,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            isPassed
                ? 'زۆر باشت کرد! بەردەوام بە فێربوون'
                : 'پێویستە لانیکەم ٦٠٪ بەدەستبهێنیت',
            style: const TextStyle(
                color: Colors.grey, fontSize: 15),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),

          // Certificate button if passed
          if (isPassed) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFFFFD700),
                    Color(0xFFFFA000),
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.amber.withOpacity(0.4),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                children: [
                  const Icon(Icons.workspace_premium,
                      color: Colors.white, size: 48),
                  const SizedBox(height: 8),
                  const Text(
                    '🎓 بەڵگەنامەکەت ئامادەیە!',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'پیرۆزبێت! تاقیکردنەوەکەت بە سەرکەوتوویی تەواوکرد',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.9),
                      fontSize: 13,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.download,
                        color: Color(0xFFFFA000)),
                    label: const Text(
                      'وەرگرتنی بەڵگەنامە',
                      style: TextStyle(
                        color: Color(0xFFFFA000),
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    onPressed: () => context
                        .go('/certificate/${widget.courseId}'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          const SizedBox(height: 16),

          const Align(
            alignment:
                AlignmentDirectional.centerEnd,
            child: Text('پێداچوونەوەی وەڵامەکان:',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
          const SizedBox(height: 12),

          ..._questions.asMap().entries.map((entry) {
            final i = entry.key;
            final q = entry.value;
            final options = List<String>.from(
                q['options'] ?? []);
            final correctIndex =
                q['correctAnswer'] as int;
            final userAnswer = _selectedAnswers[i];
            final isCorrect =
                userAnswer == correctIndex;

            return Container(
              margin:
                  const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isCorrect
                    ? AppColors.success.withOpacity(0.1)
                    : AppColors.error.withOpacity(0.1),
                borderRadius:
                    BorderRadius.circular(14),
                border: Border.all(
                  color: isCorrect
                      ? AppColors.success
                      : AppColors.error,
                ),
              ),
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        isCorrect
                            ? Icons.check_circle
                            : Icons.cancel,
                        color: isCorrect
                            ? AppColors.success
                            : AppColors.error,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          q['question'] as String? ??
                              '',
                          style: const TextStyle(
                              fontWeight:
                                  FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (!isCorrect &&
                      userAnswer != null)
                    Text(
                      'وەڵامی تۆ: ${options[userAnswer]}',
                      style: const TextStyle(
                          color: AppColors.error,
                          fontSize: 13),
                    ),
                  Text(
                    'وەڵامی درووست: ${options[correctIndex]}',
                    style: const TextStyle(
                        color: AppColors.success,
                        fontSize: 13,
                        fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            );
          }),

          const SizedBox(height: 24),
          if (!isPassed)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.refresh),
                label: const Text(
                    'دووبارە هەوڵبدەرەوە'),
                onPressed: () => setState(() {
                  _selectedAnswers = {};
                  _isSubmitted = false;
                  _currentQuestion = 0;
                  _score = 0;
                }),
              ),
            ),
        ],
      ),
    );
  }
}
