import 'dart:math';

import '../data/study_repository.dart';
import '../study_data.dart';

class StudyController {
  StudyController(this.repository);
  final StudyRepository repository;
  QuestionBank? bank;
  String? chapter;
  Set<int> wrong = {}, seen = {};
  int count = 10;
  bool shuffle = true;

  Future<void> initialize() async => _useBank(await repository.loadBank());

  Future<void> importBank(String source) async =>
      _useBank(await repository.importBank(source));

  Future<void> _useBank(QuestionBank next) async {
    final progress = await repository.loadProgress(next.key);
    bank = next;
    chapter = null;
    wrong = progress.wrong;
    seen = progress.seen;
  }

  List<Question> pool(bool onlyWrong) => bank!.questions
      .where(
        (q) =>
            (chapter == null || chapter == q.chapter) &&
            (!onlyWrong || wrong.contains(q.id)),
      )
      .toList();
  int get questionCount {
    final available = pool(false).length;
    return count == 0 ? available : min(count, available);
  }

  List<Question> start(bool onlyWrong) {
    final list = pool(onlyWrong);
    if (shuffle) list.shuffle();
    return count == 0 ? list : list.take(count).toList();
  }

  Future<void> recordAnswer(Question q, bool right) async {
    seen.add(q.id);
    if (right) {
      wrong.remove(q.id);
    } else {
      wrong.add(q.id);
    }
    await repository.saveProgress(bank!.key, wrong: wrong, seen: seen);
  }
}
