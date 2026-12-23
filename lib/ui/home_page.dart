import 'package:material_ui/material_ui.dart';

import '../data/bank_picker.dart';
import '../data/study_repository.dart';
import '../logic/study_controller.dart';
import '../logic/quiz_session.dart';
import 'bank_library.dart';
import 'colors.dart';
import 'exam_dialog.dart';
import 'labels.dart';
import 'quiz_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, this.repository = const StudyRepository()});
  final StudyRepository repository;
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final study = StudyController(widget.repository);
  String? error;
  bool busy = false;
  bool loading = true;
  @override
  void initState() {
    super.initState();
    initialize();
  }

  Future<void> initialize() async {
    try {
      await study.initialize();
      if (mounted) {
        setState(() {
          error = null;
          loading = false;
        });
        final draft = study.draft;
        if (draft?.deadline != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && !busy && study.draft == draft) openSession(draft!);
          });
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Could not load your data.');
      }
    }
  }

  void notify(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Future<void> importBank() async {
    setState(() => busy = true);
    try {
      final source = await pickBankSource();
      if (source == null) return;
      await study.importBank(source);
      notify('Imported ${questionCountLabel(study.bank!.questions.length)}.');
    } on FormatException catch (e) {
      notify('Invalid file: ${e.message}');
    } catch (_) {
      notify('Could not import the question bank. Please try again.');
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  Future<void> openLibrary() async {
    final choice = await showModalBottomSheet<BankChoice>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .8,
        maxWidth: 640,
      ),
      builder: (_) => BankLibrary(banks: study.banks, active: study.bank!),
    );
    if (!mounted || choice == null) return;
    final bank = choice.bank;
    if (bank == null) return importBank();
    if (!choice.remove && bank == study.bank) return;
    setState(() => busy = true);
    try {
      if (choice.remove) {
        await study.removeBank(bank);
      } else {
        await study.selectBank(bank);
      }
    } catch (_) {
      notify('Could not update the library. Please try again.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> start(bool onlyWrong, {bool exam = false}) async {
    Duration? duration;
    if (exam) {
      duration = await showDialog<Duration>(
        context: context,
        builder: (_) => ExamDialog(count: study.questionCount),
      );
      if (!mounted || duration == null) return;
    }
    final list = study.start(onlyWrong);
    if (list.isEmpty) {
      notify(
        'No missed questions in this section. Start a new practice session.',
      );
      return;
    }
    final previous = study.draft;
    if (previous != null) {
      final replace = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Start a new session?'),
          content: const Text(
            'This will replace your unfinished session for this bank. Your graded answers will still count toward your progress.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Replace'),
            ),
          ],
        ),
      );
      if (!mounted || replace != true) return;
    }
    await openSession(
      QuizSession(
        list,
        deadline: duration == null ? null : DateTime.now().add(duration),
      ),
    );
  }

  Future<void> openSession(QuizSession session) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QuizPage(
          questions: session.questions,
          restored: session,
          saveDraft: study.saveDraft,
          onSubmit: (results) async {
            try {
              await study.recordResults(results);
            } catch (_) {
              notify('Could not save your exam results.');
            }
          },
          onAnswer: (q, right) async {
            try {
              await study.recordAnswer(q, right);
            } catch (_) {
              notify('Could not save your progress. You can keep practicing.');
            }
          },
        ),
      ),
    );
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = study.bank;
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.asset(
                'assets/logo_mobile.jpg',
                width: 42,
                height: 42,
                fit: BoxFit.contain,
                semanticLabel: 'Studya logo',
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'studya',
              style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: -1),
            ),
          ],
        ),
        actions: [
          if (b != null)
            IconButton(
              onPressed: busy ? null : importBank,
              tooltip: 'Import JSON file',
              icon: const Icon(Icons.file_upload_outlined),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: b == null
          ? Center(
              child: error == null
                  ? loading
                        ? const CircularProgressIndicator()
                        : SingleChildScrollView(
                            padding: const EdgeInsets.all(28),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.library_books_outlined,
                                  size: 60,
                                  color: teal,
                                ),
                                const SizedBox(height: 20),
                                Text(
                                  'No question banks yet',
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineSmall,
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Choose a JSON file on your device to start practicing.',
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 24),
                                FilledButton.icon(
                                  onPressed: busy ? null : importBank,
                                  icon: const Icon(Icons.file_upload_outlined),
                                  label: const Text('Import JSON file'),
                                ),
                              ],
                            ),
                          )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(error!),
                        TextButton(
                          onPressed: initialize,
                          child: const Text('Try again'),
                        ),
                      ],
                    ),
            )
          : SafeArea(
              top: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      const Text(
                        'Practice a little.\nRemember more.',
                        style: TextStyle(
                          fontSize: 32,
                          height: 1.2,
                          fontWeight: FontWeight.w800,
                          color: ink,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Pick a chapter and set your own pace.',
                        style: TextStyle(color: Colors.black54),
                      ),
                      const SizedBox(height: 24),
                      if (study.draft case final draft?) ...[
                        Card(
                          child: ListTile(
                            leading: const Icon(
                              Icons.play_circle_fill,
                              color: teal,
                            ),
                            title: Text(
                              draft.deadline == null
                                  ? 'Resume practice'
                                  : 'Resume exam',
                            ),
                            subtitle: Text(
                              'Question ${draft.index + 1}/${draft.questions.length} · ${draft.answered} answered',
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: busy ? null : () => openSession(draft),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      Container(
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          color: ink,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TextButton.icon(
                              onPressed: busy ? null : openLibrary,
                              style: TextButton.styleFrom(
                                foregroundColor: const Color(0xFF97E4CC),
                                padding: EdgeInsets.zero,
                              ),
                              icon: const Icon(Icons.library_books_outlined),
                              label: const Text('Switch bank ▾'),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              b.displayTitle,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${questionCountLabel(b.questions.length)}  •  ${chapterCountLabel(b.chapters.length)}  •  Offline',
                              style: const TextStyle(color: Colors.white70),
                            ),
                            const SizedBox(height: 22),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: study.seen.length / b.questions.length,
                                minHeight: 7,
                                color: const Color(0xFF97E4CC),
                                backgroundColor: Colors.white12,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Practiced ${study.seen.length} of ${b.questions.length}',
                              style: const TextStyle(color: Colors.white70),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: stat(
                              Icons.task_alt,
                              study.seen.length,
                              'Practiced',
                              teal,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: stat(
                              Icons.replay_rounded,
                              study.wrong.length,
                              'To review',
                              const Color(0xFFC47425),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 28),
                      const Text(
                        'Set up your session',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: ink,
                        ),
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        key: ValueKey('${b.key}.${study.chapter}'),
                        initialValue: study.chapter ?? '',
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Chapter',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(16)),
                          ),
                        ),
                        items: [
                          const DropdownMenuItem(
                            value: '',
                            child: Text('All chapters'),
                          ),
                          ...b.chapters.map(
                            (c) => DropdownMenuItem(
                              value: c,
                              child: Text(c, overflow: TextOverflow.ellipsis),
                            ),
                          ),
                        ],
                        onChanged: (v) =>
                            setState(() => study.chapter = v == '' ? null : v),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Questions per session',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [10, 20, 30, 0]
                            .map(
                              (n) => ChoiceChip(
                                label: Text(n == 0 ? 'All' : '$n'),
                                selected: study.count == n,
                                onSelected: (_) =>
                                    setState(() => study.count = n),
                              ),
                            )
                            .toList(),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Shuffle questions'),
                        subtitle: const Text('Change the order each session'),
                        value: study.shuffle,
                        onChanged: (v) => setState(() => study.shuffle = v),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Shuffle answer choices'),
                        subtitle: const Text(
                          'Applies to practice and mock exams',
                        ),
                        value: study.shuffleAnswers,
                        onChanged: (v) =>
                            setState(() => study.shuffleAnswers = v),
                      ),
                      const SizedBox(height: 10),
                      FilledButton.icon(
                        onPressed: busy ? null : () => start(false),
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: Text(
                          'Start practice · ${questionCountLabel(study.questionCount)}',
                        ),
                      ),
                      const SizedBox(height: 10),
                      FilledButton.tonalIcon(
                        onPressed: busy ? null : () => start(false, exam: true),
                        icon: const Icon(Icons.timer_outlined),
                        label: const Text('Mock exam'),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 52),
                        ),
                        onPressed: busy ? null : () => start(true),
                        icon: const Icon(Icons.refresh),
                        label: Text(
                          'Review mistakes (${study.pool(true).length})',
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Progress is saved on this device. Use the upload icon above to import another question bank.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: Colors.black54),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  Widget stat(IconData icon, int value, String label, Color color) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      children: [
        Icon(icon, color: color),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$value',
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                label,
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
