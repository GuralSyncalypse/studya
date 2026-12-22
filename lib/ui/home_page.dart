import 'package:material_ui/material_ui.dart';

import '../data/bank_picker.dart';
import '../data/study_repository.dart';
import '../logic/study_controller.dart';
import 'colors.dart';
import 'quiz_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final study = StudyController(StudyRepository());
  String? error;
  bool importing = false;
  @override
  void initState() {
    super.initState();
    initialize();
  }

  Future<void> initialize() async {
    try {
      await study.initialize();
      if (mounted) setState(() => error = null);
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Chưa tải được dữ liệu.');
      }
    }
  }

  void notify(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Future<void> importBank() async {
    setState(() => importing = true);
    try {
      final source = await pickBankSource();
      if (source == null) return;
      await study.importBank(source);
      notify('Đã nhập ${study.bank!.questions.length} câu hỏi.');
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

  Future<void> start(bool onlyWrong) async {
    final list = study.start(onlyWrong);
    if (list.isEmpty) {
      notify('Chưa có câu sai trong phần này. Hãy bắt đầu lượt ôn mới nhé.');
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QuizPage(
          questions: list,
          onAnswer: (q, right) async {
            try {
              await study.recordAnswer(q, right);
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
                                value: study.seen.length / b.questions.length,
                                minHeight: 7,
                                color: const Color(0xFF97E4CC),
                                backgroundColor: Colors.white12,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Đã luyện ${study.seen.length}/${b.questions.length} câu',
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
                              'Câu đã luyện',
                              teal,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: stat(
                              Icons.replay_rounded,
                              study.wrong.length,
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
                        key: ValueKey('${b.key}.${study.chapter}'),
                        initialValue: study.chapter ?? '',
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
                            setState(() => study.chapter = v == '' ? null : v),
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
                                selected: study.count == n,
                                onSelected: (_) =>
                                    setState(() => study.count = n),
                              ),
                            )
                            .toList(),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Đảo thứ tự câu hỏi'),
                        subtitle: const Text('Mỗi lượt là một thử thách mới'),
                        value: study.shuffle,
                        onChanged: (v) => setState(() => study.shuffle = v),
                      ),
                      const SizedBox(height: 10),
                      FilledButton.icon(
                        onPressed: () => start(false),
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: Text('Bắt đầu ôn · ${study.questionCount} câu'),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 52),
                        ),
                        onPressed: () => start(true),
                        icon: const Icon(Icons.refresh),
                        label: Text(
                          'Ôn lại câu sai (${study.pool(true).length})',
                        ),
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
