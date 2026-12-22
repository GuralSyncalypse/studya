import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../study_data.dart';

class StudyRepository {
  Future<QuestionBank> loadBank() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('bank');
    if (saved != null) {
      try {
        return QuestionBank.parse(saved);
      } on FormatException {
        // Fall back to the bundled bank if the saved JSON is invalid.
      }
    }
    return QuestionBank.parse(await rootBundle.loadString('assets/bo_de.json'));
  }

  Future<QuestionBank> importBank(String source) async {
    final bank = QuestionBank.parse(source);
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setString('bank', bank.source)) {
      throw StateError('Không lưu được bộ đề.');
    }
    return bank;
  }

  Future<({Set<int> wrong, Set<int> seen})> loadProgress(String key) async {
    final prefs = await SharedPreferences.getInstance();
    Set<int> readIds(String kind) => (prefs.getStringList('$key.$kind') ?? [])
        .map(int.tryParse)
        .whereType<int>()
        .toSet();
    return (wrong: readIds('wrong'), seen: readIds('seen'));
  }

  Future<void> saveProgress(
    String key, {
    required Set<int> wrong,
    required Set<int> seen,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final savedWrong = await prefs.setStringList(
      '$key.wrong',
      wrong.map((id) => '$id').toList(),
    );
    final savedSeen = await prefs.setStringList(
      '$key.seen',
      seen.map((id) => '$id').toList(),
    );
    if (!savedWrong || !savedSeen) throw StateError('save failed');
  }
}
