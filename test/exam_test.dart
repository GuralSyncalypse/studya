import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:studya/study_data.dart';
import 'package:studya/ui/exam_dialog.dart';
import 'package:studya/ui/quiz_page.dart';

void main() {
  const options = {'A': 'One', 'B': 'Two', 'C': 'Three', 'D': 'Four'};
  final questions = [
    Question(1, 'Arithmetic', 'Which number is two?', options, 'B', 'Two'),
    Question.withAnswers(2, 'Arithmetic', 'Odd numbers?', options, [
      'A',
      'C',
    ], 'One and three'),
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
              child: const Text('Mock exam'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Mock exam'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '0');
    await tester.tap(find.text('Start exam'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Enter'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '45');
    await tester.tap(find.text('Start exam'));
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
    await tap(find.byTooltip('Next question'));
    await tap(find.text('C'));
    await tap(find.text('A'));
    await tap(find.byTooltip('Previous question'));
    expect(find.textContaining('Answered 2/2'), findsOneWidget);
    await tap(find.text('B'));
    expect(submissions, isEmpty);
    await tap(find.text('Submit exam'));
    await tap(find.text('Confirm submission'));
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
    await tester.tap(find.text('Submit exam'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 30));
    await tester.pumpAndSettle();
    expect(find.text('Confirm submission'), findsNothing);
    expect(find.text('Time is up · Exam submitted'), findsOneWidget);
    expect(submissions, [
      {1: true, 2: false},
    ]);
    await tester.tap(find.text('Retry missed questions'));
    await tester.pumpAndSettle();
    expect(find.text('Odd numbers?'), findsOneWidget);
    expect(find.text('Check answer'), findsOneWidget);
  });
}
