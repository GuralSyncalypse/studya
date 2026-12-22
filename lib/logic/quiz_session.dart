import 'dart:convert';

import '../study_data.dart';

class QuizSession {
  QuizSession(this.questions, {this.deadline});
  DateTime? deadline;
  final flagged = <int>{};
  final _graded = <int>{};
  bool get checked => _graded.contains(index);
  bool get allGraded => _graded.length == questions.length;
  bool isAnswered(int i) => _responses[i]?.isNotEmpty ?? false;
  bool correctAt(int i) {
    final selected = _responses[i];
    final answers = questions[i].answers;
    return selected != null &&
        selected.length == answers.length &&
        selected.containsAll(answers);
  }

  void toggleFlag() {
    if (!finished && !flagged.add(index)) flagged.remove(index);
  }

  // Each row stores the bank ID, displayed order, choices, grading lock and flag.
  // Scores are reconstructed from the bank rather than trusting saved totals.
  String encode() => jsonEncode({
    'deadline': deadline?.millisecondsSinceEpoch,
    'index': index,
    'items': [
      for (final (i, q) in questions.indexed)
        [
          q.id,
          q.optionOrder,
          _responses[i]?.join() ?? '',
          _graded.contains(i),
          flagged.contains(i),
        ],
    ],
  });

  static QuizSession? restore(QuestionBank bank, String data) {
    try {
      final json = jsonDecode(data) as Map<String, dynamic>;
      final items = json['items'] as List;
      final byId = {for (final q in bank.questions) q.id: q};
      final end = json['deadline'] as int?;
      final quiz = QuizSession(
        [],
        deadline: end == null ? null : DateTime.fromMillisecondsSinceEpoch(end),
      );
      for (final (i, row) in items.indexed) {
        final item = row as List;
        final q = byId.remove(item[0]);
        if (q == null) return null;
        final question = q.reordered(item[1] as String);
        quiz.questions.add(question);
        final response = (item[2] as String).split('').toSet();
        if (!response.every(q.options.containsKey) ||
            (!q.multiple && response.length > 1)) {
          return null;
        }
        quiz._responses[i] = response;
        if (item[3] as bool) {
          if (end != null || response.isEmpty) return null;
          quiz.index = i;
          quiz.grade();
        }
        if (item[4] as bool) quiz.flagged.add(i);
      }
      quiz.index = json['index'] as int;
      return quiz.index >= 0 && quiz.index < items.length ? quiz : null;
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    } on ArgumentError {
      return null;
    }
  }

  List<Question> questions;
  final missed = <Question>[];
  int index = 0, correct = 0;
  final _responses = <int, Set<String>>{};
  Set<String> get _selected => _responses.putIfAbsent(index, () => <String>{});
  int get answered => _responses.values.where((v) => v.isNotEmpty).length;
  Set<String> responseAt(int i) =>
      Set.unmodifiable(_responses[i] ?? <String>{});
  bool get hasSelection => _selected.isNotEmpty;
  bool isSelected(String key) => _selected.contains(key);
  bool get isCorrect => correctAt(index);
  bool finished = false;

  Question get current => questions[index];
  bool get isLast => index + 1 == questions.length;
  int get accuracy => (correct * 100 / questions.length).round();
  double get progress => _graded.length / questions.length;

  void select(String option) {
    if (finished || checked || !current.options.containsKey(option)) return;
    if (!current.multiple) _selected.clear();
    if (!_selected.add(option)) _selected.remove(option);
  }

  void goTo(int target) {
    if (!finished && target >= 0 && target < questions.length) {
      index = target;
    }
  }

  Map<int, bool> submitExam() {
    if (finished || checked) throw StateError('Exam already graded');
    final results = <int, bool>{};
    for (final (i, q) in questions.indexed) {
      final right = correctAt(i);
      results[q.id] = right;
      if (right) {
        correct++;
      } else {
        missed.add(q);
      }
    }
    finished = true;
    return results;
  }

  bool grade() {
    if (finished || checked || !hasSelection) {
      throw StateError('Cannot grade this question');
    }
    _graded.add(index);
    final right = isCorrect;
    if (right) {
      correct++;
    } else {
      missed.add(current);
    }
    return right;
  }

  void next() {
    if (!checked) return;
    if (allGraded) {
      finished = true;
      return;
    }
    do {
      index = (index + 1) % questions.length;
    } while (checked);
  }

  void retryMistakes() {
    if (!finished || missed.isEmpty) return;
    questions = List.of(missed);
    missed.clear();
    index = correct = 0;
    _responses.clear();
    _graded.clear();
    flagged.clear();
    deadline = null;
    finished = false;
  }
}
