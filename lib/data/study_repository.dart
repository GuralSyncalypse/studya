import 'package:shared_preferences/shared_preferences.dart';

import '../study_data.dart';

class StudyRepository {
  const StudyRepository();

  Future<String?> loadDraft(String key) async =>
      (await SharedPreferences.getInstance()).getString('$key.draft.v1');

  Future<void> saveDraft(String key, String? data) async {
    final prefs = await SharedPreferences.getInstance();
    final name = '$key.draft.v1';
    final ok = data == null
        ? await prefs.remove(name)
        : await prefs.setString(name, data);
    if (!ok) throw StateError('Could not save this session.');
  }

  Future<({List<QuestionBank> banks, QuestionBank? active})>
  loadLibrary() async {
    final prefs = await SharedPreferences.getInstance();
    final banks = <String, QuestionBank>{};
    // The first entry stores the selection, followed by imported JSON sources.
    final saved = prefs.getStringList('library.v1');
    final legacy = prefs.getString('bank');
    final sources = saved?.skip(1) ?? [?legacy];
    for (final source in sources) {
      try {
        final bank = QuestionBank.parse(source);
        banks.putIfAbsent(bank.key, () => bank);
      } on FormatException {
        // Keep other banks accessible if one entry is damaged.
      }
    }
    final active = banks[saved?.firstOrNull] ?? banks.values.firstOrNull;
    return (banks: banks.values.toList(), active: active);
  }

  Future<void> saveLibrary(
    List<QuestionBank> banks,
    QuestionBank? active,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setStringList('library.v1', [
      active?.key ?? '',
      for (final bank in banks) bank.source,
    ])) {
      throw StateError('Could not save the library.');
    }
    if (prefs.containsKey('bank')) await prefs.remove('bank');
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
