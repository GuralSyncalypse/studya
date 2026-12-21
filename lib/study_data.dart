import 'dart:convert';

import 'package:crypto/crypto.dart';

class Question {
  final int id;
  final String chapter, text, answer, explanation;
  final Map<String, String> options;
  Question(
    this.id,
    this.chapter,
    this.text,
    this.options,
    this.answer,
    this.explanation,
  );
}

class QuestionBank {
  final String title, source;
  final List<Question> questions;
  QuestionBank._(this.title, this.source, this.questions);
  factory QuestionBank.parse(String source) {
    final data = jsonDecode(source.replaceFirst(RegExp('^\uFEFF'), ''));
    if (data is! Map ||
        data['version'] != 1 ||
        data['title'] is! String ||
        (data['title'] as String).trim().isEmpty ||
        data['questions'] is! List ||
        (data['questions'] as List).isEmpty) {
      throw const FormatException(
        'Cần version: 1, title và danh sách questions không rỗng.',
      );
    }
    final ids = <int>{};
    final questions = <Question>[];
    for (final q in data['questions']) {
      if (q is! Map || q['id'] is! int || q['id'] <= 0 || !ids.add(q['id'])) {
        throw const FormatException('id phải là số nguyên dương, không trùng.');
      }
      for (final field in ['chapter', 'text', 'answer', 'explanation']) {
        if (q[field] is! String ||
            (field != 'explanation' && (q[field] as String).trim().isEmpty)) {
          throw FormatException('Câu ${q['id']}: sai trường $field.');
        }
      }
      final options = q['options'];
      if (options is! Map ||
          options.length != 4 ||
          !['A', 'B', 'C', 'D'].every(
            (k) =>
                options[k] is String &&
                (options[k] as String).trim().isNotEmpty,
          ) ||
          !options.containsKey(q['answer'])) {
        throw FormatException('Câu ${q['id']}: cần đủ A–D và đáp án hợp lệ.');
      }
      questions.add(
        Question(
          q['id'],
          q['chapter'],
          q['text'],
          Map<String, String>.from(options),
          q['answer'],
          q['explanation'],
        ),
      );
    }
    return QuestionBank._(data['title'], source, questions);
  }
  String get key => sha256
      .convert(
        utf8.encode(
          jsonEncode(
            questions
                .map(
                  (q) => [
                    q.id,
                    q.chapter,
                    q.text,
                    ...['A', 'B', 'C', 'D'].map((k) => q.options[k]),
                    q.answer,
                    q.explanation,
                  ],
                )
                .toList(),
          ),
        ),
      )
      .toString();
  List<String> get chapters => questions.map((q) => q.chapter).toSet().toList();
}
