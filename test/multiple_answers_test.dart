import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:studya/logic/quiz_session.dart';
import 'package:studya/study_data.dart';
import 'package:studya/ui/quiz_page.dart';

QuestionBank parse(Object? answer) => QuestionBank.parse(
  jsonEncode({
    'version': 1,
    'title': 'Số học',
    'questions': [
      {
        'id': 1,
        'chapter': 'Bài 1',
        'text': 'Số nào là số lẻ?',
        'options': {'A': 'Một', 'B': 'Hai', 'C': 'Ba', 'D': 'Bốn'},
        'answer': answer,
        'explanation': 'Số lẻ không chia hết cho hai.',
      },
    ],
  }),
);

void main() {
  test('Answer order and single-item lists preserve progress keys', () {
    expect(parse('A').key, parse(['A']).key);
    expect(parse(['C', 'A']).key, parse(['A', 'C']).key);
    expect(parse(['A', 'B']).key, isNot(parse(['A', 'C']).key));
    expect(parse(['A']).questions.single.multiple, isFalse);
    for (final bad in [
      null,
      [],
      ['A', 'A'],
      ['A', 2],
      ['E'],
      'A,C',
    ]) {
      expect(() => parse(bad), throwsFormatException);
    }
  });

  test('Mixed quiz requires an exact match and resets between questions', () {
    final multiple = parse(['C', 'A']).questions.single;
    final single = parse('B').questions.single;
    final quiz = QuizSession([multiple, single, multiple]);
    expect(quiz.grade, throwsStateError);
    quiz
      ..select('A')
      ..select('B')
      ..select('C');
    expect(quiz.grade(), isFalse);
    quiz.select('B');
    expect(quiz.isSelected('B'), isTrue);
    quiz.next();
    expect(quiz.hasSelection, isFalse);
    quiz
      ..select('A')
      ..select('B');
    expect(quiz.isSelected('A'), isFalse);
    expect(quiz.grade(), isTrue);
    quiz
      ..next()
      ..select('C')
      ..select('A');
    expect(quiz.grade(), isTrue);
    expect(quiz.correct, 2);
    expect(quiz.missed, [multiple]);
  });

  testWidgets('Toggle, show missing answers, review and retry', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final grades = <bool>[];
    await tester.pumpWidget(
      MaterialApp(
        home: QuizPage(
          questions: parse(['C', 'A']).questions,
          onAnswer: (_, right) async {
            grades.add(right);
          },
        ),
      ),
    );
    Future<void> tap(String label) async {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    expect(find.text('Chọn tất cả đáp án đúng'), findsOneWidget);
    await tap('A');
    await tap('A');
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Kiểm tra đáp án'),
          )
          .onPressed,
      isNull,
    );
    await tap('C');
    await tap('Kiểm tra đáp án');
    expect(find.text('Bỏ sót: A'), findsOneWidget);
    await tap('A');
    expect(find.text('Bỏ sót: A'), findsOneWidget);
    await tap('Xem kết quả');
    expect(find.text('Đáp án A · Một\nĐáp án C · Ba'), findsOneWidget);
    await tap('Luyện lại câu sai');
    expect(find.byIcon(Icons.check_box), findsNothing);
    await tap('C');
    await tap('A');
    await tap('Kiểm tra đáp án');
    expect(grades, [false, true]);
  });
}
