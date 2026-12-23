import 'package:material_ui/material_ui.dart';

import '../logic/quiz_session.dart';
import 'colors.dart';
import 'labels.dart';

class ExamReview extends StatelessWidget {
  const ExamReview({super.key, required this.session});
  final QuizSession session;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Exam review')),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: session.questions.length,
            separatorBuilder: (_, _) => const Divider(height: 36),
            itemBuilder: (context, i) {
              final q = session.questions[i];
              final selected = session.responseAt(i).toList()..sort();
              final correct = session.correctAt(i);
              final status = selected.isEmpty
                  ? 'Unanswered'
                  : correct
                  ? 'Correct'
                  : 'Incorrect';
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Question ${i + 1} · $status',
                          style: TextStyle(
                            color: correct ? teal : Colors.red.shade800,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      if (session.flagged.contains(i))
                        const Icon(
                          Icons.flag,
                          color: Colors.deepOrange,
                          semanticLabel: 'Flagged',
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    q.text,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final key in ['A', 'B', 'C', 'D'])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            q.answers.contains(key)
                                ? Icons.check_circle
                                : selected.contains(key)
                                ? Icons.cancel
                                : Icons.circle_outlined,
                            color: q.answers.contains(key)
                                ? teal
                                : selected.contains(key)
                                ? Colors.red
                                : Colors.blueGrey,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(child: Text('$key. ${q.options[key]}')),
                        ],
                      ),
                    ),
                  Text(
                    'Your answer: ${selected.isEmpty ? "Unanswered" : selected.join(", ")}',
                  ),
                  Text(
                    correctAnswerLabel(q.answers),
                    style: const TextStyle(
                      color: teal,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    q.explanation.isEmpty
                        ? 'No explanation available.'
                        : q.explanation,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    ),
  );
}