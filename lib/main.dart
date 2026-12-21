import 'dart:convert';
import 'dart:math';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'study_data.dart';

void main() => runApp(const StudyApp());
const ink = Color(0xFF192F39);
const teal = Color(0xFF087F73);

class StudyApp extends StatelessWidget {
  const StudyApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Studya',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: teal),
      scaffoldBackgroundColor: const Color(0xFFF5F7F6),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFFF5F7F6),
        foregroundColor: ink,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
    ),
    home: const HomePage(),
  );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  SharedPreferences? prefs;
  QuestionBank? bank;
  String? error, chapter;
  Set<int> wrong = {}, seen = {};
  int count = 10;
  bool shuffle = true, importing = false;
  @override
  void initState() {
    super.initState();
    initialize();
  }

  Future<void> initialize() async {
    try {
      prefs = await SharedPreferences.getInstance();
      final saved = prefs!.getString('bank');
      QuestionBank b;
      try {
        b = QuestionBank.parse(
          saved ?? await rootBundle.loadString('assets/bo_de.json'),
        );
      } on FormatException {
        b = QuestionBank.parse(
          await rootBundle.loadString('assets/bo_de.json'),
        );
      }
      if (mounted) {
        setState(() {
          useBank(b);
          error = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Chưa tải được dữ liệu.');
      }
    }
  }

  void useBank(QuestionBank b) {
    bank = b;
    chapter = null;
    wrong = readIds('wrong');
    seen = readIds('seen');
  }

  Set<int> readIds(String kind) =>
      (prefs!.getStringList('${bank!.key}.$kind') ?? [])
          .map(int.tryParse)
          .whereType<int>()
          .toSet();
  void notify(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Future<void> importBank() async {
    setState(() => importing = true);
    try {
      final result = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (result == null) {
        return;
      }
      final bytes = await result.readAsBytes();

      final b = QuestionBank.parse(utf8.decode(bytes));
      if (!await prefs!.setString('bank', b.source)) {
        throw StateError('Không lưu được bộ đề.');
      }
      if (mounted) {
        setState(() => useBank(b));
        notify('Đã nhập ${b.questions.length} câu hỏi.');
      }
    } on FormatException catch (e) {
      notify('File không hợp lệ: ${e.message}');
    } catch (_) {
      notify('Không nhập được bộ đề. Hãy thử lại.');
    } finally {
      if (mounted) {
        setState(() => importing = false);
      }
    }
  }

  List<Question> pool(bool onlyWrong) => bank!.questions
      .where(
        (q) =>
            (chapter == null || chapter == q.chapter) &&
            (!onlyWrong || wrong.contains(q.id)),
      )
      .toList();
  Future<void> start(bool onlyWrong) async {
    final list = pool(onlyWrong);
    if (list.isEmpty) {
      notify('Chưa có câu sai trong phần này. Hãy bắt đầu lượt ôn mới nhé.');
      return;
    }
    if (shuffle) {
      list.shuffle(Random());
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QuizPage(
          questions: count == 0 ? list : list.take(count).toList(),
          onAnswer: (q, right) async {
            seen.add(q.id);
            if (right) {
              wrong.remove(q.id);
            } else {
              wrong.add(q.id);
            }
            try {
              final a = await prefs!.setStringList(
                '${bank!.key}.wrong',
                wrong.map((e) => '$e').toList(),
              );
              final b = await prefs!.setStringList(
                '${bank!.key}.seen',
                seen.map((e) => '$e').toList(),
              );
              if (!a || !b) {
                throw StateError('save failed');
              }
            } catch (_) {
              notify('Chưa lưu được tiến độ. Bạn vẫn có thể tiếp tục ôn.');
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
    final b = bank;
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
                semanticLabel: 'Logo Studya',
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
          IconButton(
            onPressed: b == null || importing ? null : importBank,
            tooltip: 'Nhập bộ đề JSON',
            icon: const Icon(Icons.file_upload_outlined),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: b == null
          ? Center(
              child: error == null
                  ? const CircularProgressIndicator()
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(error!),
                        TextButton(
                          onPressed: initialize,
                          child: const Text('Thử lại'),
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
                        'Mỗi ngày một chút,\nnhớ lâu hơn.',
                        style: TextStyle(
                          fontSize: 32,
                          height: 1.2,
                          fontWeight: FontWeight.w800,
                          color: ink,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Một khoảng tập trung nhỏ cho kiến thức của bạn.',
                        style: TextStyle(color: Colors.black54),
                      ),
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          color: ink,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(
                                  Icons.auto_stories_rounded,
                                  color: Color(0xFF97E4CC),
                                ),
                                SizedBox(width: 10),
                                Text(
                                  'BỘ ĐỀ CỦA BẠN',
                                  style: TextStyle(
                                    color: Color(0xFF97E4CC),
                                    fontSize: 12,
                                    letterSpacing: 1.5,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              b.title == 'de_bai'
                                  ? 'An toàn mạng máy tính'
                                  : b.title,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${b.questions.length} câu hỏi  •  ${b.chapters.length} bài  •  Offline',
                              style: const TextStyle(color: Colors.white70),
                            ),
                            const SizedBox(height: 22),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: seen.length / b.questions.length,
                                minHeight: 7,
                                color: const Color(0xFF97E4CC),
                                backgroundColor: Colors.white12,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Đã luyện ${seen.length}/${b.questions.length} câu',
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
                              seen.length,
                              'Câu đã luyện',
                              teal,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: stat(
                              Icons.replay_rounded,
                              wrong.length,
                              'Câu cần ôn',
                              const Color(0xFFC47425),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 28),
                      const Text(
                        'Thiết kế lượt ôn',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: ink,
                        ),
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        key: ValueKey('${b.key}.$chapter'),
                        initialValue: chapter ?? '',
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Nội dung',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(16)),
                          ),
                        ),
                        items: [
                          const DropdownMenuItem(
                            value: '',
                            child: Text('Tất cả các bài'),
                          ),
                          ...b.chapters.map(
                            (c) => DropdownMenuItem(
                              value: c,
                              child: Text(c, overflow: TextOverflow.ellipsis),
                            ),
                          ),
                        ],
                        onChanged: (v) =>
                            setState(() => chapter = v == '' ? null : v),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Số câu mỗi lượt',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [10, 20, 30, 0]
                            .map(
                              (n) => ChoiceChip(
                                label: Text(n == 0 ? 'Tất cả' : '$n câu'),
                                selected: count == n,
                                onSelected: (_) => setState(() => count = n),
                              ),
                            )
                            .toList(),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Đảo thứ tự câu hỏi'),
                        subtitle: const Text('Mỗi lượt là một thử thách mới'),
                        value: shuffle,
                        onChanged: (v) => setState(() => shuffle = v),
                      ),
                      const SizedBox(height: 10),
                      FilledButton.icon(
                        onPressed: () => start(false),
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: Text(
                          'Bắt đầu ôn · ${count == 0 ? pool(false).length : min(count, pool(false).length)} câu',
                        ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 52),
                        ),
                        onPressed: () => start(true),
                        icon: const Icon(Icons.refresh),
                        label: Text('Ôn lại câu sai (${pool(true).length})'),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Tiến độ tự lưu trên thiết bị. Nhập bộ đề JSON bằng biểu tượng ở góc trên.',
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

class QuizPage extends StatefulWidget {
  final List<Question> questions;
  final Future<void> Function(Question, bool) onAnswer;
  const QuizPage({super.key, required this.questions, required this.onAnswer});
  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> {
  late List<Question> questions = widget.questions;
  final scroll = ScrollController();
  final missed = <Question>[];
  int index = 0, correct = 0;
  String? selected;
  bool checked = false, saving = false, finished = false;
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
    if (saving || selected == null) {
      return;
    }
    if (!checked) {
      final q = questions[index];
      final right = selected == q.answer;
      setState(() {
        checked = true;
        saving = true;
        if (right) {
          correct++;
        } else {
          missed.add(q);
        }
      });
      try {
        await widget.onAnswer(q, right);
      } finally {
        if (mounted) {
          setState(() => saving = false);
        }
      }
      return;
    }
    setState(() {
      if (index + 1 == questions.length) {
        finished = true;
      } else {
        index++;
        selected = null;
        checked = false;
      }
    });
    if (scroll.hasClients) {
      scroll.jumpTo(0);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: finished,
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
        title: Text(finished ? 'Kết quả lượt ôn' : 'Đang ôn tập'),
        actions: [
          if (!finished)
            Padding(
              padding: const EdgeInsets.only(right: 20),
              child: Center(
                child: Text(
                  '${index + 1}/${questions.length}',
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
            child: finished ? results() : questionBody(),
          ),
        ),
      ),
      bottomNavigationBar: finished
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
                child: FilledButton(
                  onPressed: selected == null || saving ? null : advance,
                  child: Text(
                    saving
                        ? 'Đang lưu…'
                        : !checked
                        ? 'Kiểm tra đáp án'
                        : index + 1 == questions.length
                        ? 'Xem kết quả'
                        : 'Câu tiếp theo →',
                  ),
                ),
              ),
            ),
    ),
  );
  Widget questionBody() {
    final q = questions[index];
    return ListView(
      controller: scroll,
      padding: const EdgeInsets.all(20),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: (index + (checked ? 1 : 0)) / questions.length,
            minHeight: 6,
          ),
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
        if (checked)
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
                  selected == q.answer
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
    final right = checked && key == q.answer;
    final wrong = checked && key == selected && !right;
    final color = right
        ? teal
        : wrong
        ? const Color(0xFFBD3838)
        : selected == key
        ? teal
        : const Color(0xFFDDE4E1);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        selected: selected == key,
        child: Material(
          color: right
              ? const Color(0xFFE1F3EB)
              : wrong
              ? const Color(0xFFFFECEA)
              : selected == key
              ? const Color(0xFFEDF8F4)
              : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(
              color: color,
              width: selected == key || right ? 2 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: checked ? null : () => setState(() => selected = key),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 15,
                    backgroundColor: selected == key || right
                        ? color
                        : const Color(0xFFF0F3F2),
                    child: Text(
                      key,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: selected == key || right ? Colors.white : ink,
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
        '$correct/${questions.length}',
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 60,
          color: teal,
          fontWeight: FontWeight.w900,
        ),
      ),
      Text(
        '${(correct * 100 / questions.length).round()}% chính xác · ${missed.length} câu cần ôn lại',
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 28),
      if (missed.isNotEmpty)
        FilledButton.icon(
          onPressed: () => setState(() {
            questions = List.of(missed);
            missed.clear();
            index = correct = 0;
            selected = null;
            checked = finished = false;
          }),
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
      ...missed.map(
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
