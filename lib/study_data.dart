import 'dart:convert';

import 'package:crypto/crypto.dart';

class Question {
  final int id;
  final String optionOrder;
  final String chapter, text, explanation;
  final Set<String> answers;
  bool get multiple => answers.length > 1;
  final Map<String, String> options;
  Question(
    int id,
    String chapter,
    String text,
    Map<String, String> options,
    String answer,
    String explanation,
  ) : this.withAnswers(id, chapter, text, options, [answer], explanation);

  Question.withAnswers(
    this.id,
    this.chapter,
    this.text,
    this.options,
    Iterable<String> answers,
    this.explanation, {
    this.optionOrder = 'ABCD',
  }) : answers = Set.unmodifiable(answers.toList()..sort()) {
    if (this.answers.isEmpty ||
        this.answers.length != answers.length ||
        !this.answers.every(options.containsKey)) {
      throw FormatException(
        'Question $id: Choose at least one answer from A–D without duplicates.',
      );
    }
  }
  Question reordered(String order) {
    if (order == 'ABCD') return this;
    const labels = ['A', 'B', 'C', 'D'];
    if (order.length != 4 || !labels.every(order.contains)) {
      throw const FormatException('Invalid option order');
    }
    final mapped = <String, String>{};
    final correct = <String>[];
    for (final (i, original) in order.split('').indexed) {
      mapped[labels[i]] = options[original]!;
      if (answers.contains(original)) correct.add(labels[i]);
    }
    var note = explanation;
    if (RegExp(r'\b[A-D]\b').hasMatch(note)) {
      final mapping = labels.map(
        (key) => '$key → ${labels[order.indexOf(key)]}',
      );
      note += '\n\nOriginal → current order: ${mapping.join(' · ')}';
    }
    return Question.withAnswers(
      id,
      chapter,
      text,
      mapped,
      correct,
      note,
      optionOrder: order,
    );
  }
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
        'Expected version 1, a title and a nonempty questions array.',
      );
    }
    final ids = <int>{};
    final questions = <Question>[];
    for (final q in data['questions']) {
      if (q is! Map || q['id'] is! int || q['id'] <= 0 || !ids.add(q['id'])) {
        throw const FormatException(
          'Each question ID must be a unique positive integer.',
        );
      }
      for (final field in ['chapter', 'text', 'explanation']) {
        if (q[field] is! String ||
            (field != 'explanation' && (q[field] as String).trim().isEmpty)) {
          throw FormatException('Question ${q['id']}: Invalid $field field.');
        }
      }
      final options = q['options'];
      if (options is! Map ||
          options.length != 4 ||
          !['A', 'B', 'C', 'D'].every(
            (k) =>
                options[k] is String &&
                (options[k] as String).trim().isNotEmpty,
          )) {
        throw FormatException(
          'Question ${q['id']}: Provide four nonempty options labeled A–D.',
        );
      }
      final raw = q['answer'];
      final answers = raw is List ? raw : [raw];
      if (answers.any((value) => value is! String)) {
        throw FormatException('Question ${q['id']}: Invalid answer field.');
      }
      questions.add(
        Question.withAnswers(
          q['id'],
          q['chapter'],
          q['text'],
          Map<String, String>.from(options),
          answers.cast<String>(),
          q['explanation'],
        ),
      );
    }
    return QuestionBank._(data['title'], source, questions);
  }
  String get displayTitle =>
      title == 'de_bai' ? 'Computer Network Security' : title;

  late final String key = sha256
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
                    // Preserve the original progress key for single-answer banks.
                    q.multiple ? q.answers.toList() : q.answers.single,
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
