import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/utils/extension.dart';

class PageSelector extends StatelessWidget {
  const PageSelector({
    super.key,
    required this.currentPage,
    required this.pages,
    required this.onPageChange,
    this.isSliver,
  });

  final int currentPage;

  final int pages;

  final AsyncValueSetter<int> onPageChange;

  final bool? isSliver;

  @override
  Widget build(BuildContext context) {
    if (pages <= 1) {
      return isSliver ?? true
          ? const SliverToBoxAdapter()
          : const SizedBox.shrink();
    }
    final controls = Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        TextButton(
          onPressed: currentPage <= 1
              ? null
              : () => onPageChange(currentPage - 1),
          child: const Text('上一页'),
        ),
        TextButton(
          onPressed: () => _selectPage(context),
          child: Text(
            '$currentPage / $pages',
            semanticsLabel: '第 $currentPage 页，共 $pages 页，跳转到指定页',
            style: AppTheme.subhead.copyWith(
              color: context.colorScheme.primary,
            ),
          ),
        ),
        TextButton(
          onPressed: currentPage >= pages
              ? null
              : () => onPageChange(currentPage + 1),
          child: const Text('下一页'),
        ),
      ],
    );
    if (isSliver == false) return controls;
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.pagePadding,
          vertical: 6,
        ),
        child: controls,
      ),
    );
  }

  Future<void> _selectPage(BuildContext context) async {
    final page = await showDialog<int>(
      context: context,
      builder: (dialog) {
        String input = '';
        return StatefulBuilder(
          builder: (context, update) {
            final page = int.tryParse(input);
            final valid = page != null && page >= 1 && page <= pages;
            void submit() {
              if (valid) Navigator.pop(dialog, page);
            }

            return AlertDialog(
              scrollable: true,
              title: const Text('跳转到指定页'),
              content: TextField(
                autofocus: true,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  labelText: '页码（1–$pages）',
                  errorText: !valid && input.isNotEmpty
                      ? '请输入 1 到 $pages 之间的页码'
                      : null,
                ),
                onChanged: (value) => update(() => input = value),
                onSubmitted: (_) => submit(),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialog),
                  child: const Text('取消'),
                ),
                FilledButton(
                  onPressed: valid ? submit : null,
                  child: const Text('跳转'),
                ),
              ],
            );
          },
        );
      },
    );
    if (context.mounted && page != null && page != currentPage) {
      await onPageChange(page);
    }
  }
}
