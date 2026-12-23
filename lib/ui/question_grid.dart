import 'package:material_ui/material_ui.dart';

import '../logic/quiz_session.dart';
import 'colors.dart';

class QuestionGrid extends StatelessWidget {
  const QuestionGrid({super.key, required this.session});
  final QuizSession session;

  @override
  Widget build(BuildContext context) => Dialog(
    insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 32),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520, maxHeight: 620),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Question navigator',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                CloseButton(onPressed: () => Navigator.pop(context)),
              ],
            ),
            Text(
              'Answered ${session.answered}/${session.questions.length} · Flagged ${session.flagged.length}',
            ),
            const SizedBox(height: 12),
            const Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                _Legend(Icons.check_circle, teal, 'Answered'),
                _Legend(
                  Icons.radio_button_unchecked,
                  Colors.blueGrey,
                  'Unanswered',
                ),
                _Legend(Icons.flag, Colors.deepOrange, 'Flagged'),
                _Legend(Icons.crop_square, Colors.blue, 'Current'),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 68,
                  mainAxisExtent: 52,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                ),
                itemCount: session.questions.length,
                itemBuilder: (context, i) {
                  final done = session.isAnswered(i);
                  final current = session.index == i;
                  final flag = session.flagged.contains(i);
                  return Semantics(
                    selected: current,
                    label:
                        'Question ${i + 1}, ${done ? "answered" : "unanswered"}${flag ? ", flagged" : ""}',
                    child: Material(
                      color: done
                          ? const Color(0xFFD8F3E9)
                          : const Color(0xFFF3F5F6),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: current
                              ? Colors.blue
                              : done
                              ? teal
                              : Colors.blueGrey.shade200,
                          width: current ? 3 : 1,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => Navigator.pop(context, i),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Text(
                              '${i + 1}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: done ? teal : ink,
                              ),
                            ),
                            if (flag)
                              const Positioned(
                                top: 2,
                                right: 2,
                                child: Icon(
                                  Icons.flag,
                                  size: 15,
                                  color: Colors.deepOrange,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Legend extends StatelessWidget {
  const _Legend(this.icon, this.color, this.label);
  final IconData icon;
  final Color color;
  final String label;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, color: color, size: 16),
      const SizedBox(width: 4),
      Text(label),
    ],
  );
}
