import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../logic/quiz_session.dart';
import '../study_data.dart';
import 'colors.dart';
import 'labels.dart';
import 'exam_review.dart';
import 'question_grid.dart';

class QuizPage extends StatefulWidget {
  final List<Question> questions;
  final Future<void> Function(Question, bool) onAnswer;
  final Duration? examDuration;
  final QuizSession? restored;
  final Future<void> Function(QuizSession?)? saveDraft;
  final Future<void> Function(Map<int, bool>)? onSubmit;
  const QuizPage({
    super.key,
    required this.questions,
    required this.onAnswer,
    this.examDuration,
    this.restored,
    this.saveDraft,
    this.onSubmit,
  }) : assert(examDuration == null || onSubmit != null);
  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> {
  late final session = widget.restored ?? QuizSession(widget.questions);
  final scroll = ScrollController();
  bool saving = false;
  Timer? timer;
  DateTime? get deadline => session.deadline;
  int initialSeconds = 0;
  DialogRoute<int>? grid;
  bool warned = false;

  Future<void> checkpoint({bool clear = false}) async {
    try {
      await widget.saveDraft?.call(clear || session.finished ? null : session);
    } catch (_) {
      if (mounted && !warned) {
        warned = true;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save your session.')),
        );
      }
    }
  }

  Future<void> showGrid() async {
    if (saving || session.finished || grid != null) return;
    if (expired) {
      tick();
      return;
    }
    final route = DialogRoute<int>(
      context: context,
      builder: (_) => QuestionGrid(session: session),
    );
    grid = route;
    final target = await Navigator.of(context).push(route);
    grid = null;
    if (mounted && target != null && !session.finished) {
      move(target - session.index);
    }
  }

  int seconds = 0;
  bool timedOut = false;
  bool get exam => deadline != null;
  DialogRoute<bool>? pending;
  late final AppLifecycleListener lifecycle;

  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(onResume: tick);
    final duration = widget.examDuration;
    if (duration != null) session.deadline ??= DateTime.now().add(duration);
    checkpoint();
    if (!exam) return;
    initialSeconds = seconds = max(
      0,
      (deadline!.difference(DateTime.now()).inMilliseconds / 1000).ceil(),
    );
    if (seconds == 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) tick();
      });
      return;
    }
    timer = Timer.periodic(const Duration(seconds: 1), (_) => tick());
  }

  bool get expired => exam && !DateTime.now().isBefore(deadline!);

  void tick() {
    if (!exam || session.finished) return;
    final remaining = min(
      (deadline!.difference(DateTime.now()).inMilliseconds / 1000).ceil(),
      initialSeconds - (timer?.tick ?? 0),
    );
    if (remaining <= 0) {
      submit(timeout: true);
    } else if (remaining != seconds) {
      setState(() => seconds = remaining);
    }
  }

  Future<void> submit({bool timeout = false}) async {
    if (session.finished || !exam) return;
    timer?.cancel();
    final board = grid;
    if (board != null && board.isActive) {
      Navigator.of(context).removeRoute(board);
    }
    final dialog = pending;
    if (dialog != null && dialog.isActive) {
      Navigator.of(context).removeRoute(dialog);
    }
    final results = session.submitExam();
    setState(() {
      timedOut = timeout;
      saving = true;
    });
    try {
      await widget.onSubmit!(results);
      await checkpoint(clear: true);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> confirmExam({bool discard = false}) async {
    if (pending != null || session.finished) return;
    if (expired) return submit(timeout: true);
    bool keep = false;
    final route = DialogRoute<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(discard ? 'Leave exam?' : 'Submit exam?'),
        content: Text(
          discard
              ? 'Save your exam to resume later or discard it. The timer keeps running while you are away.'
              : 'You answered ${session.answered} of ${session.questions.length} questions. Unanswered questions count as incorrect.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Continue'),
          ),
          if (discard && widget.saveDraft != null)
            TextButton(
              onPressed: () {
                keep = true;
                Navigator.pop(context, true);
              },
              child: const Text('Save and exit'),
            ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(discard ? 'Discard exam' : 'Confirm submission'),
          ),
        ],
      ),
    );
    pending = route;
    final accepted = await Navigator.of(context).push(route);
    pending = null;
    if (!mounted || session.finished || accepted != true) return;
    if (expired) return submit(timeout: true);
    if (discard) {
      timer?.cancel();
      await checkpoint(clear: !keep);
      if (mounted) Navigator.pop(context);
    } else {
      await submit();
    }
  }

  void move(int delta) {
    if (expired) {
      tick();
      return;
    }
    setState(() => session.goTo(session.index + delta));
    checkpoint();
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  Widget examControls() => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Row(
        children: [
          IconButton.outlined(
            tooltip: 'Previous question',
            onPressed: session.index == 0 ? null : () => move(-1),
            icon: const Icon(Icons.arrow_back),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton(
              onPressed: () => confirmExam(),
              child: const Text('Submit exam'),
            ),
          ),
          const SizedBox(width: 12),
          IconButton.outlined(
            tooltip: 'Next question',
            onPressed: session.isLast ? null : () => move(1),
            icon: const Icon(Icons.arrow_forward),
          ),
        ],
      ),
    ),
  );

  @override
  void dispose() {
    timer?.cancel();
    lifecycle.dispose();
    scroll.dispose();
    super.dispose();
  }

  Future<bool> confirmExit() async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Pause practice?'),
          content: const Text(
            'You can resume from this question on the home screen.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Keep practicing'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Pause'),
            ),
          ],
        ),
      ) ??
      false;
  Future<void> advance() async {
    if (saving || !session.hasSelection) return;
    if (!session.checked) {
      final right = session.grade();
      checkpoint();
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
    checkpoint();
    if (scroll.hasClients) {
      scroll.jumpTo(0);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: session.finished && !saving,
    onPopInvokedWithResult: (didPop, result) async {
      if (didPop || saving || session.finished) {
        return;
      }
      if (exam) {
        await confirmExam(discard: true);
        return;
      }
      final exit = await confirmExit();
      if (exit && context.mounted) {
        Navigator.of(context).pop();
      }
    },
    child: Scaffold(
      appBar: AppBar(
        title: Text(
          exam
              ? (session.finished ? 'Exam results' : 'Mock exam')
              : session.finished
              ? 'Practice results'
              : 'Practice',
        ),
        actions: [
          if (exam && !session.finished)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Text(
                  '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}',
                  style: TextStyle(
                    color: seconds <= 60 ? Colors.red : teal,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
            ),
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
          : exam
          ? examControls()
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
                child: FilledButton(
                  onPressed: !session.hasSelection || saving ? null : advance,
                  child: Text(
                    saving
                        ? 'Saving…'
                        : !session.checked
                        ? 'Check answer'
                        : session.allGraded
                        ? 'View results'
                        : 'Next question →',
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
          child: LinearProgressIndicator(
            value: exam
                ? session.answered / session.questions.length
                : session.progress,
            minHeight: 6,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: Text(
                exam
                    ? '${q.chapter} · Answered ${session.answered}/${session.questions.length}'
                    : q.chapter,
                style: const TextStyle(
                  color: teal,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            IconButton(
              tooltip: session.flagged.contains(session.index)
                  ? 'Remove flag'
                  : 'Flag for review',
              icon: Icon(
                session.flagged.contains(session.index)
                    ? Icons.flag
                    : Icons.outlined_flag,
                color: session.flagged.contains(session.index)
                    ? Colors.deepOrange
                    : ink,
              ),
              onPressed: () {
                if (expired) {
                  tick();
                  return;
                }
                setState(session.toggleFlag);
                checkpoint();
              },
            ),
            IconButton(
              tooltip: 'Question navigator',
              onPressed: saving ? null : showGrid,
              icon: const Icon(Icons.grid_view_rounded),
            ),
          ],
        ),
        const SizedBox(height: 6),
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
        if (q.multiple) ...[
          const Text(
            'Select all correct answers',
            style: TextStyle(color: teal, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
        ],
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
                  session.isCorrect
                      ? 'Correct! Well done.'
                      : 'Incorrect · ${correctAnswerLabel(q.answers)}',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (q.multiple &&
                    q.answers.any((key) => !session.isSelected(key)))
                  Text(
                    'Missed: ${q.answers.where((key) => !session.isSelected(key)).join(', ')}',
                  ),
                const SizedBox(height: 10),
                Text(
                  q.explanation.isEmpty
                      ? 'No explanation available.'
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
    final selected = session.isSelected(key);
    final right = session.checked && q.answers.contains(key);
    final missed = q.multiple && right && !selected;
    final wrong = session.checked && selected && !right;
    final color = right
        ? teal
        : wrong
        ? const Color(0xFFBD3838)
        : selected
        ? teal
        : const Color(0xFFDDE4E1);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        selected: selected,
        child: Material(
          color: right
              ? const Color(0xFFE1F3EB)
              : wrong
              ? const Color(0xFFFFECEA)
              : selected
              ? const Color(0xFFEDF8F4)
              : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: color, width: selected || right ? 2 : 1),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: session.checked
                ? null
                : () {
                    if (expired) {
                      tick();
                      return;
                    }
                    setState(() => session.select(key));
                    checkpoint();
                  },
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 15,
                    backgroundColor: selected || right
                        ? color
                        : const Color(0xFFF0F3F2),
                    child: Text(
                      key,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: selected || right ? Colors.white : ink,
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
                  if (missed)
                    const Icon(
                      Icons.error_outline,
                      color: teal,
                      semanticLabel: 'Missed correct answer',
                    )
                  else if (q.multiple && !session.checked)
                    Icon(
                      selected
                          ? Icons.check_box
                          : Icons.check_box_outline_blank,
                      color: selected ? teal : Colors.black45,
                    )
                  else if (right || wrong)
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

  String _responseLabel(Question q) {
    final choices = session.responseAt(session.questions.indexOf(q)).toList()
      ..sort();
    return choices.isEmpty ? 'Unanswered' : choices.join(', ');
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
      Text(
        exam
            ? (timedOut ? 'Time is up · Exam submitted' : 'Exam submitted')
            : 'Practice complete!',
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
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
        '${session.accuracy}% correct · ${session.missed.length} to review',
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 28),
      if (exam)
        Text(
          'Unanswered: ${session.questions.length - session.answered}',
          textAlign: TextAlign.center,
        ),
      if (exam) ...[
        const SizedBox(height: 12),
        FilledButton.tonalIcon(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => ExamReview(session: session),
            ),
          ),
          icon: const Icon(Icons.fact_check_outlined),
          label: const Text('Review all questions'),
        ),
        const SizedBox(height: 12),
      ],
      if (session.missed.isNotEmpty)
        FilledButton.icon(
          onPressed: saving
              ? null
              : () => setState(() {
                  session.retryMistakes();
                  checkpoint();
                }),
          icon: const Icon(Icons.replay),
          label: const Text('Retry missed questions'),
        ),
      const SizedBox(height: 12),
      OutlinedButton(
        onPressed: saving ? null : () => Navigator.pop(context),
        child: const Padding(
          padding: EdgeInsets.all(14),
          child: Text('Back to home'),
        ),
      ),
      const SizedBox(height: 28),
      ...session.missed.map(
        (q) => ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.bookmark_outline, color: Color(0xFFC47425)),
          title: Text(q.text, maxLines: 2, overflow: TextOverflow.ellipsis),
          subtitle: Text(
            [
              if (exam) 'Your answer: ${_responseLabel(q)}',
              ...q.answers.map((key) => 'Answer $key · ${q.options[key]}'),
              if (exam && q.explanation.isNotEmpty) q.explanation,
            ].join('\n'),
          ),
        ),
      ),
    ],
  );
}
