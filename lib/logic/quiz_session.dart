import '../study_data.dart';

class QuizSession {
  QuizSession(this.questions);
  List<Question> questions;
  final missed = <Question>[];
  int index = 0, correct = 0;
  String? selected;
  bool checked = false, finished = false;

  Question get current => questions[index];
  bool get isLast => index + 1 == questions.length;
  int get accuracy => (correct * 100 / questions.length).round();
  double get progress => (index + (checked ? 1 : 0)) / questions.length;

  void select(String option) {
    if (!checked) selected = option;
  }

  bool grade() {
    if (checked || selected == null) {
      throw StateError('Cannot grade this question');
    }
    checked = true;
    final right = selected == current.answer;
    if (right) {
      correct++;
    } else {
      missed.add(current);
    }
    return right;
  }

  void next() {
    if (!checked) return;
    if (isLast) {
      finished = true;
    } else {
      index++;
      selected = null;
      checked = false;
    }
  }

  void retryMistakes() {
    if (!finished || missed.isEmpty) return;
    questions = List.of(missed);
    missed.clear();
    index = correct = 0;
    selected = null;
    checked = finished = false;
  }
}
