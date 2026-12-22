import 'package:material_ui/material_ui.dart';

import '../logic/quiz_session.dart';
import '../study_data.dart';
import 'colors.dart';

class QuizPage extends StatefulWidget {
  final List<Question> questions;
  final Future<void> Function(Question, bool) onAnswer;
  const QuizPage({super.key, required this.questions, required this.onAnswer});
  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> {
  late final session = QuizSession(widget.questions);
  final scroll = ScrollController();
  bool saving = false;
  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  Future<bool> confirmExit() async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Dừng lượt ôn?'),
          content: const Text(
            'Các câu đã trả lời vẫn được lưu. Bạn có thể bắt đầu lượt mới sau.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Học tiếp'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Dừng lượt'),
            ),
          ],
        ),
      ) ??
      false;
  Future<void> advance() async {
    if (saving || session.selected == null) return;
    if (!session.checked) {
      final right = session.grade();
      setState(() => saving = true);
      try {
        await widget.onAnswer(session.current, right);
      } finally {
        if (mounted) {
          setState(() => saving = false);
        }
      }
      return;
    }
    setState(session.next);
    if (scroll.hasClients) {
      scroll.jumpTo(0);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: session.finished,
    onPopInvokedWithResult: (didPop, result) async {
      if (didPop) {
        return;
      }
      final exit = await confirmExit();
      if (exit && context.mounted) {
        Navigator.of(context).pop();
      }
    },
    child: Scaffold(
      appBar: AppBar(
        title: Text(session.finished ? 'Kết quả lượt ôn' : 'Đang ôn tập'),
        actions: [
          if (!session.finished)
            Padding(
              padding: const EdgeInsets.only(right: 20),
              child: Center(
                child: Text(
                  '${session.index + 1}/${session.questions.length}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: session.finished ? results() : questionBody(),
          ),
        ),
      ),
      bottomNavigationBar: session.finished
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
                child: FilledButton(
                  onPressed: session.selected == null || saving
                      ? null
                      : advance,
                  child: Text(
                    saving
                        ? 'Đang lưu…'
                        : !session.checked
                        ? 'Kiểm tra đáp án'
                        : session.isLast
                        ? 'Xem kết quả'
                        : 'Câu tiếp theo →',
                  ),
                ),
              ),
            ),
    ),
  );
  Widget questionBody() {
    final q = session.current;
    return ListView(
      controller: scroll,
      padding: const EdgeInsets.all(20),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(value: session.progress, minHeight: 6),
        ),
        const SizedBox(height: 22),
        Text(
          q.chapter,
          style: const TextStyle(color: teal, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        Text(
          q.text,
          style: const TextStyle(
            fontSize: 23,
            height: 1.4,
            fontWeight: FontWeight.w700,
            color: ink,
          ),
        ),
        const SizedBox(height: 24),
        ...['A', 'B', 'C', 'D'].map((key) => option(q, key)),
        if (session.checked)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF3DB),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  session.selected == q.answer
                      ? 'Chính xác! Bạn làm tốt lắm.'
                      : 'Chưa đúng · Đáp án ${q.answer}',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  q.explanation.isEmpty
                      ? 'Câu này chưa có giải thích.'
                      : q.explanation,
                  style: const TextStyle(fontSize: 15, height: 1.6),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget option(Question q, String key) {
    final right = session.checked && key == q.answer;
    final wrong = session.checked && key == session.selected && !right;
    final color = right
        ? teal
        : wrong
        ? const Color(0xFFBD3838)
        : session.selected == key
        ? teal
        : const Color(0xFFDDE4E1);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        selected: session.selected == key,
        child: Material(
          color: right
              ? const Color(0xFFE1F3EB)
              : wrong
              ? const Color(0xFFFFECEA)
              : session.selected == key
              ? const Color(0xFFEDF8F4)
              : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(
              color: color,
              width: session.selected == key || right ? 2 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: session.checked
                ? null
                : () => setState(() => session.select(key)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 15,
                    backgroundColor: session.selected == key || right
                        ? color
                        : const Color(0xFFF0F3F2),
                    child: Text(
                      key,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: session.selected == key || right
                            ? Colors.white
                            : ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      q.options[key]!,
                      style: const TextStyle(fontSize: 16, height: 1.5),
                    ),
                  ),
                  if (right || wrong)
                    Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: Icon(
                        right ? Icons.check_circle : Icons.cancel,
                        color: color,
                        size: 20,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget results() => ListView(
    padding: const EdgeInsets.all(24),
    children: [
      const SizedBox(height: 30),
      const CircleAvatar(
        radius: 44,
        backgroundColor: Color(0xFFE1F3EB),
        child: Icon(Icons.emoji_events_outlined, size: 48, color: teal),
      ),
      const SizedBox(height: 24),
      const Text(
        'Thêm một bước tiến!',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 12),
      Text(
        '${session.correct}/${session.questions.length}',
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 60,
          color: teal,
          fontWeight: FontWeight.w900,
        ),
      ),
      Text(
        '${session.accuracy}% chính xác · ${session.missed.length} câu cần ôn lại',
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 28),
      if (session.missed.isNotEmpty)
        FilledButton.icon(
          onPressed: () => setState(session.retryMistakes),
          icon: const Icon(Icons.replay),
          label: const Text('Luyện lại câu sai'),
        ),
      const SizedBox(height: 12),
      OutlinedButton(
        onPressed: () => Navigator.pop(context),
        child: const Padding(
          padding: EdgeInsets.all(14),
          child: Text('Về trang chủ'),
        ),
      ),
      const SizedBox(height: 28),
      ...session.missed.map(
        (q) => ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.bookmark_outline, color: Color(0xFFC47425)),
          title: Text(q.text, maxLines: 2, overflow: TextOverflow.ellipsis),
          subtitle: Text('Đáp án ${q.answer} · ${q.options[q.answer]}'),
        ),
      ),
    ],
  );
}
