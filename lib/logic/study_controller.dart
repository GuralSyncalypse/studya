import 'dart:math';

import '../data/study_repository.dart';
import '../study_data.dart';
import 'quiz_session.dart';

class StudyController {
  StudyController(this.repository);
  final StudyRepository repository;
  QuestionBank? bank;
  QuizSession? draft;
  Future<void> _pending = Future.value();

  Future<void> saveDraft(QuizSession? session) {
    draft = session;
    final key = bank!.key;
    final data = session?.encode();
    // Serialize writes so a delayed save cannot resurrect a completed attempt.
    final write = _pending.then((_) => repository.saveDraft(key, data));
    _pending = write.catchError((Object _) {});
    return write;
  }

  String? chapter;
  Set<int> wrong = {}, seen = {};
  int count = 10;
  bool shuffle = true;
  bool shuffleAnswers = false;

  List<QuestionBank> _banks = [];
  List<QuestionBank> get banks => List.unmodifiable(_banks);

  Future<void> initialize() async {
    final library = await repository.loadLibrary();
    await _useBank(library.active, library.banks, persist: false);
  }

  Future<void> importBank(String source) async {
    final imported = QuestionBank.parse(source);
    final existing = _banks.where((b) => b.key == imported.key).firstOrNull;
    if (existing != null) return selectBank(existing);
    await _useBank(imported, [..._banks, imported]);
  }

  Future<void> selectBank(QuestionBank next) async {
    if (!_banks.contains(next)) throw ArgumentError.value(next);
    await _useBank(next, _banks);
  }

  Future<void> removeBank(QuestionBank target) async {
    if (!_banks.contains(target)) throw ArgumentError.value(target);
    final remaining = [..._banks]..remove(target);
    if (target == bank) {
      await _useBank(remaining.firstOrNull, remaining);
    } else {
      await repository.saveLibrary(remaining, bank!);
      _banks = remaining;
    }
  }

  Future<void> _useBank(
    QuestionBank? next,
    List<QuestionBank> library, {
    bool persist = true,
  }) async {
    final progress = next == null
        ? (wrong: <int>{}, seen: <int>{})
        : await repository.loadProgress(next.key);
    await _pending;
    final snapshot = next == null ? null : await repository.loadDraft(next.key);
    final restored = next == null || snapshot == null
        ? null
        : QuizSession.restore(next, snapshot);
    if (persist) await repository.saveLibrary(library, next);
    draft = restored;
    _banks = library;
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
    final chosen = count == 0 ? list : list.take(count).toList();
    return shuffleAnswers ? chosen.map(_shuffleOptions).toList() : chosen;
  }

  Question _shuffleOptions(Question q) {
    const labels = ['A', 'B', 'C', 'D'];
    final order = [...labels];
    do {
      order.shuffle();
    } while (order.join() == 'ABCD');
    return q.reordered(order.join());
  }

  Future<void> recordAnswer(Question q, bool right) async {
    await recordResults({q.id: right});
  }

  Future<void> recordResults(Map<int, bool> results) async {
    for (final entry in results.entries) {
      seen.add(entry.key);
      if (entry.value) {
        wrong.remove(entry.key);
      } else {
        wrong.add(entry.key);
      }
    }
    await repository.saveProgress(bank!.key, wrong: wrong, seen: seen);
  }
}
