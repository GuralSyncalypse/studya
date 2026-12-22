import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

class ExamDialog extends StatefulWidget {
  const ExamDialog({super.key, required this.count});
  final int count;
  @override
  State<ExamDialog> createState() => _ExamDialogState();
}

class _ExamDialogState extends State<ExamDialog> {
  final input = TextEditingController(text: '30');
  String? error;
  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  void start() {
    final minutes = int.tryParse(input.text);
    if (minutes == null || minutes < 1 || minutes > 1440) {
      setState(() => error = 'Nhập từ 1 đến 1440 phút');
      return;
    }
    Navigator.pop(context, Duration(minutes: minutes));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text('Thi thử · ${widget.count} câu'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'Bạn có thể quay lại sửa đáp án trước khi nộp. Hết giờ, bài tự nộp và câu bỏ trống tính là sai.',
        ),
        const SizedBox(height: 20),
        TextField(
          controller: input,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onTap: () => input.selection = TextSelection(
            baseOffset: 0,
            extentOffset: input.text.length,
          ),
          onSubmitted: (_) => start(),
          decoration: InputDecoration(
            labelText: 'Thời gian (phút)',
            border: const OutlineInputBorder(),
            errorText: error,
          ),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Hủy'),
      ),
      FilledButton(onPressed: start, child: const Text('Bắt đầu thi')),
    ],
  );
}
