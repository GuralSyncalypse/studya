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
    expect(find.text('Chưa có bộ đề'), findsOneWidget);
    expect(find.text('Nhập bộ đề JSON'), findsOneWidget);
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
    final toggle = find.text('Đảo thứ tự đáp án');
    await tester.scrollUntilVisible(toggle, 250);
    await tester.ensureVisible(toggle);
    await tester.pumpAndSettle();
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Thi thử'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Thi thử'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '5');
    await tester.tap(find.text('Bắt đầu thi'));
    await tester.pumpAndSettle();
    expect(find.text('05:00'), findsOneWidget);
    expect(find.text('1/10'), findsOneWidget);
    await tester.tap(find.text('Nộp bài'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xác nhận nộp'));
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
    await tester.scrollUntilVisible(find.textContaining('Bắt đầu ôn'), 250);
    await tester.ensureVisible(find.textContaining('Bắt đầu ôn'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Bắt đầu ôn'));
    await tester.pumpAndSettle();
    expect(find.text('Đang ôn tập'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Kiểm tra đáp án'),
          )
          .onPressed,
      isNull,
    );
  });

  testWidgets('Library switches banks and confirms removal', (tester) async {
    final data = jsonDecode(File('assets/bo_de_02.json').readAsStringSync());
    data['title'] = 'Đề thứ hai';
    data['questions'][0]['text'] = 'Câu hỏi mới?';
    SharedPreferences.setMockInitialValues({});
    final other = QuestionBank.parse(jsonEncode(data));
    await repository.saveLibrary([
      other,
      QuestionBank.parse(File('assets/bo_de_02.json').readAsStringSync()),
    ], other);
    await tester.pumpWidget(const StudyApp(repository: repository));
    await tester.pumpAndSettle();
    expect(find.text('Đề thứ hai'), findsOneWidget);
    await tester.tap(find.textContaining('Đổi bộ đề'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Internet of Things (IoT)'));
    await tester.pumpAndSettle();
    expect(find.text('Đề thứ hai'), findsNothing);
    await tester.tap(find.textContaining('Đổi bộ đề'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Gỡ bộ đề').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gỡ'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Đổi bộ đề'));
    await tester.pumpAndSettle();
    expect(find.text('Đề thứ hai'), findsNothing);
    await tester.tap(find.byTooltip('Gỡ bộ đề'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gỡ'));
    await tester.pumpAndSettle();
    expect(find.text('Chưa có bộ đề'), findsOneWidget);
  });

  testWidgets('Quiz locks grading, scores and retries only mistakes', (
    tester,
  ) async {
    final questions = [
      Question(
        1,
        'Bài 1',
        'Câu hỏi một?',
        {'A': 'Một', 'B': 'Hai', 'C': 'Ba', 'D': 'Bốn'},
        'B',
        'Giải thích một',
      ),
      Question(
        2,
        'Bài 1',
        'Câu hỏi hai?',
        {'A': 'Một', 'B': 'Hai', 'C': 'Ba', 'D': 'Bốn'},
        'A',
        'Giải thích hai',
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
    await tester.tap(find.text('Kiểm tra đáp án'));
    await tester.pumpAndSettle();
    expect(answers, [false]);
    await tester.tap(find.text('B'));
    await tester.pump();
    expect(answers.length, 1);
    await tester.tap(find.text('Câu tiếp theo →'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('A'));
    await tester.pump();
    await tester.tap(find.text('Kiểm tra đáp án'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xem kết quả'));
    await tester.pumpAndSettle();
    expect(find.text('1/2'), findsOneWidget);
    expect(answers, [false, true]);
    await tester.tap(find.text('Luyện lại câu sai'));
    await tester.pumpAndSettle();
    expect(find.text('Câu hỏi một?'), findsOneWidget);
    expect(find.text('1/1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
