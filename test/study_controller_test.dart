import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:studya/data/study_repository.dart';
import 'package:studya/logic/study_controller.dart';
import 'package:studya/study_data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final source = File('assets/bo_de_02.json').readAsStringSync();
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
    'Shuffling preserves correct option texts, bank identity and progress',
    () async {
      study
        ..shuffle = false
        ..shuffleAnswers = true
        ..count = 0;
      final mixed = study.start(false);
      for (final (i, q) in mixed.indexed) {
        final original = bank.questions[i];
        expect(q.id, original.id);
        expect(q.options.values, unorderedEquals(original.options.values));
        expect(
          q.answers.map((k) => q.options[k]),
          unorderedEquals(original.answers.map((k) => original.options[k])),
        );
      }
      final multi = mixed.firstWhere((q) => q.id == 67);
      expect(multi.explanation, contains('Original → current order'));
      expect(mixed.first.options, isNot(first.options));
      expect(study.bank!.questions.first.options, first.options);
      await study.recordResults({first.id: true, mixed.last.id: false});
      await study.initialize();
      expect(study.wrong, {mixed.last.id});
      expect(study.seen, {first.id, mixed.last.id});
    },
  );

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
    await study.selectBank(study.banks.first);
    await study.recordAnswer(first, true);
    await study.initialize();
    expect(study.wrong, isEmpty);
    expect(study.seen, {first.id});
    await study.selectBank(study.banks.last);
    expect(study.wrong, {first.id});
  });

  test(
    'Legacy bank survives switching, restart, duplicate import and removal',
    () async {
      final data = jsonDecode(source);
      data['title'] = 'Second bank';
      data['questions'][0]['text'] = 'New question?';
      final other = jsonEncode(data);
      SharedPreferences.setMockInitialValues({'bank': other});
      await study.initialize();
      expect(study.bank!.title, 'Second bank');
      await study.recordAnswer(study.bank!.questions.first, false);
      study.chapter = first.chapter;
      await study.importBank(source);
      expect(study.chapter, isNull);
      await study.initialize();
      expect(study.bank!.key, bank.key);
      expect(study.banks, hasLength(2));
      await study.importBank(other);
      await study.initialize();
      expect(study.banks, hasLength(2));
      expect(study.bank!.title, 'Second bank');
      await study.removeBank(study.bank!);
      await study.initialize();
      expect(study.banks.single.key, bank.key);
      await study.removeBank(study.bank!);
      await study.initialize();
      expect(study.bank, isNull);
      expect(study.banks, isEmpty);
      await study.importBank(other);
      expect(study.wrong, {first.id});
    },
  );

  test('Invalid import preserves saved bank and progress', () async {
    await expectLater(study.importBank('{'), throwsFormatException);
    expect((await SharedPreferences.getInstance()).getString('bank'), source);
    expect(study.wrong, {first.id});
  });

  test('Invalid saved JSON leaves library empty', () async {
    SharedPreferences.setMockInitialValues({'bank': '{'});
    await study.initialize();
    expect(study.bank, isNull);
  });
}
