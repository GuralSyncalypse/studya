import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:studya/app.dart';
import 'package:studya/data/study_repository.dart';
import 'package:studya/logic/quiz_session.dart';
import 'package:studya/logic/study_controller.dart';
import 'package:studya/study_data.dart';
import 'package:studya/ui/quiz_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const repo = StudyRepository();
  final bank = QuestionBank.parse(
    jsonEncode({
      'version': 1,
      'title': 'Sample bank',
      'questions': [
        for (var i = 1; i <= 3; i++)
          {
            'id': i,
            'chapter': 'Chapter 1',
            'text': 'Prompt $i',
            'options': {'A': 'One', 'B': 'Two', 'C': 'Three', 'D': 'Four'},
            'answer': i == 2 ? ['A', 'C'] : 'B',
            'explanation': 'Explanation $i',
          },
      ],
    }),
  );
  setUp(() => SharedPreferences.setMockInitialValues({'bank': bank.source}));
  Future<void> tap(WidgetTester t, Finder f) async {
    await t.ensureVisible(f);
    await t.tap(f);
    await t.pumpAndSettle();
  }

  test('Restore out-of-order practice and grade once per question', () async {
    final controller = StudyController(repo);
    await controller.initialize();
    final quiz = QuizSession([
      bank.questions[1].reordered('CADB'),
      bank.questions.last,
      bank.questions.first,
    ]);
    quiz
      ..goTo(2)
      ..select('B')
      ..grade()
      ..toggleFlag()
      ..next();
    expect(quiz.index, 0);
    quiz
      ..select('A')
      ..select('B')
      ..grade();
    await controller.saveDraft(quiz);
    final fresh = StudyController(repo);
    await fresh.initialize();
    final restored = fresh.draft!;
    expect(restored.questions.map((q) => q.id), [2, 3, 1]);
    expect(restored.current.options, quiz.current.options);
    expect(restored.flagged, {2});
    expect(restored.correct, 2);
    expect(restored.grade, throwsStateError);
    restored
      ..goTo(2)
      ..next();
    expect(restored.index, 1);
    restored
      ..select('C')
      ..grade()
      ..next();
    expect(restored.finished, isTrue);
    expect(restored.missed.single.id, 3);
    restored.retryMistakes();
    expect(restored.flagged, isEmpty);
    expect(restored.checked, isFalse);
    expect(restored.answered, 0);
  });

  test('Broken drafts do not prevent loading the bank and clearing wins over pending writes', () async {
    await repo.saveDraft(bank.key, '{"items":[[]]}');
    final study = StudyController(repo);
    await study.initialize();
    expect(study.draft, isNull);
    expect(study.bank!.key, bank.key);
    final quiz = QuizSession(bank.questions);
    await Future.wait([study.saveDraft(quiz), study.saveDraft(null)]);
    expect(await repo.loadDraft(bank.key), isNull);
  });

  testWidgets('Practice keeps selection and flag after widget restart', (
    t,
  ) async {
    final quiz = QuizSession(bank.questions);
    await repo.saveDraft(bank.key, quiz.encode());
    await t.pumpWidget(const StudyApp());
    await t.pumpAndSettle();
    await tap(t, find.text('Resume practice'));
    await tap(t, find.byTooltip('Question navigator'));
    await tap(t, find.text('2'));
    await tap(t, find.byTooltip('Flag for review'));
    await tap(t, find.text('A'));
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(const StudyApp());
    await t.pumpAndSettle();
    await tap(t, find.text('Resume practice'));
    expect(find.text('Prompt 2'), findsOneWidget);
    expect(find.byTooltip('Remove flag'), findsOneWidget);
    expect(find.byIcon(Icons.check_box), findsOneWidget);
    await tap(t, find.byTooltip('Remove flag'));
    expect(find.byTooltip('Flag for review'), findsOneWidget);
  });

  testWidgets(
    'Restart restores the original exam deadline and timeout closes the grid',
    (t) async {
      final quiz = QuizSession(
        bank.questions,
        deadline: DateTime.now().add(const Duration(seconds: 45)),
      );
      quiz
        ..select('B')
        ..goTo(1)
        ..toggleFlag()
        ..select('C');
      await repo.saveDraft(bank.key, quiz.encode());
      await t.pumpWidget(const StudyApp());
      await t.pumpAndSettle();
      expect(find.text('Prompt 2'), findsOneWidget);
      expect(find.textContaining('00:4'), findsOneWidget);
      expect(find.byTooltip('Remove flag'), findsOneWidget);
      await tap(t, find.byTooltip('Question navigator'));
      expect(find.textContaining('Flagged 1'), findsOneWidget);
      await t.pump(const Duration(seconds: 46));
      await t.pumpAndSettle();
      expect(find.text('Time is up · Exam submitted'), findsOneWidget);
      expect(find.text('1/3'), findsOneWidget);
      expect(await repo.loadDraft(bank.key), isNull);
      expect((await repo.loadProgress(bank.key)).wrong, {2, 3});
      await tap(t, find.text('Review all questions'));
      expect(find.text('Question 1 · Correct'), findsOneWidget);
      expect(find.text('Explanation 1'), findsOneWidget);
      await t.scrollUntilVisible(find.text('Explanation 3'), 200);
      expect(find.text('Question 3 · Unanswered'), findsOneWidget);
      expect(find.text('Question 2 · Incorrect'), findsOneWidget);
      expect(find.text('Correct answers: A, C'), findsOneWidget);
    },
  );

  testWidgets('Save and exit, resume, then discard without grading', (t) async {
    final quiz = QuizSession(
      bank.questions,
      deadline: DateTime.now().add(const Duration(minutes: 5)),
    );
    await repo.saveDraft(bank.key, quiz.encode());
    await t.pumpWidget(const StudyApp());
    await t.pumpAndSettle();
    await tap(t, find.text('B'));
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    await tap(t, find.text('Save and exit'));
    final saved = QuizSession.restore(bank, (await repo.loadDraft(bank.key))!)!;
    expect(
      saved.deadline!.millisecondsSinceEpoch,
      quiz.deadline!.millisecondsSinceEpoch,
    );
    expect(saved.responseAt(0), {'B'});
    await tap(t, find.text('Resume exam'));
    expect(find.textContaining('Answered 1/3'), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    await tap(t, find.text('Discard exam'));
    expect(await repo.loadDraft(bank.key), isNull);
    expect((await repo.loadProgress(bank.key)).seen, isEmpty);
    expect(find.text('Resume exam'), findsNothing);
  });

  testWidgets('Expired exam immediately submits without granting more time', (
    t,
  ) async {
    final quiz = QuizSession(
      bank.questions,
      deadline: DateTime.now().subtract(const Duration(minutes: 1)),
    );
    quiz.select('B');
    await repo.saveDraft(bank.key, quiz.encode());
    await t.pumpWidget(const StudyApp());
    await t.pumpAndSettle();
    expect(find.byType(QuizPage), findsOneWidget);
    expect(find.text('Time is up · Exam submitted'), findsOneWidget);
    expect(find.text('1/3'), findsOneWidget);
    expect(await repo.loadDraft(bank.key), isNull);
  });
}
