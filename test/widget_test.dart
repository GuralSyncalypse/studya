import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:studya/data/study_repository.dart';
import 'package:studya/main.dart';
import 'package:studya/study_data.dart';

void main() {
  const repository = StudyRepository();
  testWidgets('Fresh install invites the first import', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const StudyApp());
    await tester.pumpAndSettle();
    expect(find.text('No question banks yet'), findsOneWidget);
    expect(find.text('Import JSON file'), findsOneWidget);
  });

  test('README example imports both question types in English', () {
    final markdown = File('README.md').readAsStringSync();
    final example = markdown.split('```json').last.split('```').first;
    final bank = QuestionBank.parse(example);
    expect(bank.questions.first.answers, {'B'});
    expect(bank.questions.last.answers, {'A', 'C'});
  });

  test('IoT bank has 240 valid questions and rejects duplicate ids', () {
    final source = File('assets/bo_de_02.json').readAsStringSync();
    final bank = QuestionBank.parse(source);
    expect(bank.questions.length, 240);
    expect(bank.chapters.length, 18);
    final data = jsonDecode(source);
    data['questions'].add(data['questions'][0]);
    expect(() => QuestionBank.parse(jsonEncode(data)), throwsFormatException);
  });

  testWidgets('Start a shuffled timed exam from home and persist results', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final source = File('assets/bo_de_02.json').readAsStringSync();
    SharedPreferences.setMockInitialValues({'bank': source});
    await tester.pumpWidget(const StudyApp());
    await tester.pumpAndSettle();
    final toggle = find.text('Shuffle answer choices');
    await tester.scrollUntilVisible(toggle, 250);
    await tester.ensureVisible(toggle);
    await tester.pumpAndSettle();
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Mock exam'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mock exam'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '5');
    await tester.tap(find.text('Start exam'));
    await tester.pumpAndSettle();
    expect(find.text('05:00'), findsOneWidget);
    expect(find.text('1/10'), findsOneWidget);
    await tester.tap(find.text('Submit exam'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm submission'));
    await tester.pumpAndSettle();
    expect(find.text('0/10'), findsOneWidget);
    final progress = await repository.loadProgress(
      QuestionBank.parse(source).key,
    );
    expect(progress.wrong, hasLength(10));
  });

  testWidgets('Home loads saved bank and starts a quiz', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues({
      'bank': File('assets/bo_de_02.json').readAsStringSync(),
    });
    await tester.pumpWidget(const StudyApp(repository: repository));
    await tester.pumpAndSettle();
    expect(find.text('Internet of Things (IoT)'), findsOneWidget);
    await tester.scrollUntilVisible(find.textContaining('Start practice'), 250);
    await tester.ensureVisible(find.textContaining('Start practice'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Start practice'));
    await tester.pumpAndSettle();
    expect(find.text('Practice'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Check answer'),
          )
          .onPressed,
      isNull,
    );
  });

  testWidgets('Library switches banks and confirms removal', (tester) async {
    final data = jsonDecode(File('assets/bo_de_02.json').readAsStringSync());
    data['title'] = 'Second bank';
    data['questions'][0]['text'] = 'New question?';
    SharedPreferences.setMockInitialValues({});
    final other = QuestionBank.parse(jsonEncode(data));
    await repository.saveLibrary([
      other,
      QuestionBank.parse(File('assets/bo_de_02.json').readAsStringSync()),
    ], other);
    await tester.pumpWidget(const StudyApp(repository: repository));
    await tester.pumpAndSettle();
    expect(find.text('Second bank'), findsOneWidget);
    await tester.tap(find.textContaining('Switch bank'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Internet of Things (IoT)'));
    await tester.pumpAndSettle();
    expect(find.text('Second bank'), findsNothing);
    await tester.tap(find.textContaining('Switch bank'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Remove question bank').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Switch bank'));
    await tester.pumpAndSettle();
    expect(find.text('Second bank'), findsNothing);
    await tester.tap(find.byTooltip('Remove question bank'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(find.text('No question banks yet'), findsOneWidget);
  });

  testWidgets('Quiz locks grading, scores and retries only mistakes', (
    tester,
  ) async {
    final questions = [
      Question(
        1,
        'Chapter 1',
        'First question?',
        {'A': 'One', 'B': 'Two', 'C': 'Three', 'D': 'Four'},
        'B',
        'First explanation',
      ),
      Question(
        2,
        'Chapter 1',
        'Second question?',
        {'A': 'One', 'B': 'Two', 'C': 'Three', 'D': 'Four'},
        'A',
        'Second explanation',
      ),
    ];
    final answers = <bool>[];
    await tester.pumpWidget(
      MaterialApp(
        home: QuizPage(
          questions: questions,
          onAnswer: (_, right) async {
            answers.add(right);
          },
        ),
      ),
    );
    await tester.tap(find.text('A'));
    await tester.pump();
    await tester.tap(find.text('Check answer'));
    await tester.pumpAndSettle();
    expect(answers, [false]);
    await tester.tap(find.text('B'));
    await tester.pump();
    expect(answers.length, 1);
    await tester.tap(find.text('Next question →'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('A'));
    await tester.pump();
    await tester.tap(find.text('Check answer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View results'));
    await tester.pumpAndSettle();
    expect(find.text('1/2'), findsOneWidget);
    expect(answers, [false, true]);
    await tester.tap(find.text('Retry missed questions'));
    await tester.pumpAndSettle();
    expect(find.text('First question?'), findsOneWidget);
    expect(find.text('1/1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
