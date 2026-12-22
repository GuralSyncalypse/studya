import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:studya/data/study_repository.dart';
import 'package:studya/logic/study_controller.dart';
import 'package:studya/study_data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final source = File('assets/bo_de.json').readAsStringSync();
  final bank = QuestionBank.parse(source);
  final first = bank.questions.first;
  late StudyController study;

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'bank': source,
      '${bank.key}.wrong': ['${first.id}'],
      '${bank.key}.seen': ['${first.id}'],
    });
    study = StudyController(StudyRepository());
    await study.initialize();
  });

  test(
    'Chapter, mistake and count filters preserve bank order without shuffle',
    () {
      study.shuffle = false;
      expect(study.start(false), hasLength(10));
      study.count = 0;
      study.chapter = first.chapter;
      final expected = bank.questions.where((q) => q.chapter == first.chapter);
      expect(study.questionCount, expected.length);
      expect(study.start(false).map((q) => q.id), expected.map((q) => q.id));
      expect(study.start(true).single.id, first.id);
      study.chapter = bank.chapters.last;
      expect(study.start(true), isEmpty);
    },
  );

  test('Progress survives switching banks and correcting a mistake', () async {
    expect(study.wrong, {first.id});
    final other = jsonDecode(source);
    other['questions'][0]['text'] = 'New question?';
    await study.importBank(jsonEncode(other));
    expect(study.seen, isEmpty);
    expect(study.wrong, isEmpty);
    await study.recordAnswer(study.bank!.questions.first, false);
    await study.importBank(source);
    await study.recordAnswer(first, true);
    await study.initialize();
    expect(study.wrong, isEmpty);
    expect(study.seen, {first.id});
    await study.importBank(jsonEncode(other));
    expect(study.wrong, {first.id});
  });

  test('Invalid import preserves saved bank and progress', () async {
    await expectLater(study.importBank('{'), throwsFormatException);
    expect((await SharedPreferences.getInstance()).getString('bank'), source);
    expect(study.wrong, {first.id});
  });

  test('Invalid saved JSON falls back to bundled bank', () async {
    SharedPreferences.setMockInitialValues({'bank': '{'});
    await study.initialize();
    expect(study.bank!.key, bank.key);
  });
}
