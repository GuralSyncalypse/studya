import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:studya/main.dart';
import 'package:studya/study_data.dart';

void main() {
  test('Bundled bank has 101 valid questions and rejects duplicate ids', () {
    final source = File('assets/bo_de.json').readAsStringSync();
    final bank = QuestionBank.parse(source);
    expect(bank.questions.length, 101);
    expect(bank.chapters.length, 6);
    final data = jsonDecode(source);
    data['questions'].add(data['questions'][0]);
    expect(() => QuestionBank.parse(jsonEncode(data)), throwsFormatException);
  });

  testWidgets('Home loads saved bank and starts a quiz', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues({
      'bank': File('assets/bo_de.json').readAsStringSync(),
    });
    await tester.pumpWidget(const StudyApp());
    await tester.pumpAndSettle();
    expect(find.text('An toàn mạng máy tính'), findsOneWidget);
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
