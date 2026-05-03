class Question {
  const Question({
    this.id,
    required this.contentId,
    required this.questionText,
    required this.correctAnswer,
    required this.options,
  });

  final int? id;
  final int contentId;
  final String questionText;
  final String correctAnswer;
  final List<String> options; // [option1, option2, option3, option4]

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'content_id': contentId,
      'question_text': questionText,
      'correct_answer': correctAnswer,
      'options': options.join('||'), // Store as pipe-separated string
    };
  }

  factory Question.fromMap(Map<String, dynamic> map) {
    return Question(
      id: map['id'],
      contentId: map['content_id'],
      questionText: map['question_text'],
      correctAnswer: map['correct_answer'],
      options: (map['options'] as String).split('||'),
    );
  }
}
