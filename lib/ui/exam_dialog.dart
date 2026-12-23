import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'labels.dart';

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
      setState(() => error = 'Enter 1 to 1,440 minutes');
      return;
    }
    Navigator.pop(context, Duration(minutes: minutes));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text('Mock exam · ${questionCountLabel(widget.count)}'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'You can change your answers before submitting. The exam submits automatically when time runs out. Unanswered questions count as incorrect.',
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
            labelText: 'Time limit (minutes)',
            border: const OutlineInputBorder(),
            errorText: error,
          ),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(onPressed: start, child: const Text('Start exam')),
    ],
  );
}
