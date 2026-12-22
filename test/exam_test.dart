import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:studya/study_data.dart';
import 'package:studya/ui/exam_dialog.dart';
import 'package:studya/ui/quiz_page.dart';

void main() {
  const options = {'A': 'Một', 'B': 'Hai', 'C': 'Ba', 'D': 'Bốn'};
  final questions = [
    Question(1, 'Số học', 'Số hai?', options, 'B', 'Hai'),
    Question.withAnswers(2, 'Số học', 'Số lẻ?', options, [
      'A',
      'C',
    ], 'Một và ba'),
  ];
  final submissions = <Map<int, bool>>[];
  Future<void> open(WidgetTester tester) async {
    submissions.clear();
    await tester.pumpWidget(
      MaterialApp(
        home: QuizPage(
          questions: questions,
          examDuration: const Duration(minutes: 1),
          onAnswer: (_, _) async => fail('Graded before submission'),
          onSubmit: (results) async {
            submissions.add(results);
          },
        ),
      ),
    );
  }

  testWidgets('Time is entered in whole minutes', (tester) async {
    Duration? duration;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                duration = await showDialog<Duration>(
                  context: context,
                  builder: (_) => const ExamDialog(count: 2),
                );
              },
              child: const Text('Thi thử'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Thi thử'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '0');
    await tester.tap(find.text('Bắt đầu thi'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Nhập từ'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '45');
    await tester.tap(find.text('Bắt đầu thi'));
    await tester.pumpAndSettle();
    expect(duration, const Duration(minutes: 45));
  });
  testWidgets('Navigate, change answers and submit once', (tester) async {
    await open(tester);
    expect(find.text('01:00'), findsOneWidget);
    Future<void> tap(Finder f) async {
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    await tap(find.text('A'));
    await tap(find.byTooltip('Câu tiếp theo'));
    await tap(find.text('C'));
    await tap(find.text('A'));
    await tap(find.byTooltip('Câu trước'));
    expect(find.textContaining('Đã làm 2/2'), findsOneWidget);
    await tap(find.text('B'));
    expect(submissions, isEmpty);
    await tap(find.text('Nộp bài'));
    await tap(find.text('Xác nhận nộp'));
    expect(find.text('2/2'), findsOneWidget);
    await tester.pump(const Duration(minutes: 2));
    expect(submissions, [
      {1: true, 2: true},
    ]);
  });
  testWidgets('Timeout during confirmation grades blanks and allows practice', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.text('B'));
    await tester.pump(const Duration(seconds: 30));
    expect(find.text('00:30'), findsOneWidget);
    await tester.tap(find.text('Nộp bài'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 30));
    await tester.pumpAndSettle();
    expect(find.text('Xác nhận nộp'), findsNothing);
    expect(find.text('Hết giờ · Đã tự nộp bài'), findsOneWidget);
    expect(submissions, [
      {1: true, 2: false},
    ]);
    await tester.tap(find.text('Luyện lại câu sai'));
    await tester.pumpAndSettle();
    expect(find.text('Số lẻ?'), findsOneWidget);
    expect(find.text('Kiểm tra đáp án'), findsOneWidget);
  });
}
