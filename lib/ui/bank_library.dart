import 'package:material_ui/material_ui.dart';

import '../study_data.dart';

typedef BankChoice = ({QuestionBank? bank, bool remove});

class BankLibrary extends StatelessWidget {
  const BankLibrary({super.key, required this.banks, required this.active});
  final List<QuestionBank> banks;
  final QuestionBank active;

  Future<void> confirmRemoval(BuildContext context, QuestionBank bank) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Gỡ bộ đề?'),
        content: Text(
          'Gỡ “${bank.displayTitle}” khỏi thư viện? Tiến độ vẫn được giữ nếu bạn nhập lại đề này.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Gỡ'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      Navigator.pop<BankChoice>(context, (bank: bank, remove: true));
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Thư viện bộ đề',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: banks.length,
              itemBuilder: (context, index) {
                final bank = banks[index];
                final selected = bank == active;
                final duplicateTitle = banks.any(
                  (other) =>
                      other != bank && other.displayTitle == bank.displayTitle,
                );
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                  selected: selected,
                  leading: Icon(
                    selected
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                  ),
                  title: Text(bank.displayTitle),
                  subtitle: Text(
                    [
                      if (selected) 'Đang dùng',
                      '${bank.questions.length} câu',
                      '${bank.chapters.length} bài',
                      if (duplicateTitle) bank.questions.first.text,
                    ].join(' • '),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onTap: () => Navigator.pop<BankChoice>(context, (
                    bank: bank,
                    remove: false,
                  )),
                  trailing: IconButton(
                    tooltip: 'Gỡ bộ đề',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => confirmRemoval(context, bank),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () =>
                Navigator.pop<BankChoice>(context, (bank: null, remove: false)),
            icon: const Icon(Icons.add),
            label: const Text('Nhập bộ đề JSON'),
          ),
        ],
      ),
    ),
  );
}
