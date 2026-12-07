import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/utils/extension.dart';
import 'package:haka_comic/widgets/toast.dart';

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
    final Widget child = Row(
      children: [
        _PageButton(
          label: '上一页',
          onPressed: currentPage <= 1 ? null : () => onPageChange(currentPage - 1),
        ),
        const Spacer(),
        // iOS 里"当前状态"是纯文字，不做成按钮外观。
        GestureDetector(
          onTap: () => showPageSelector(context, pages, onPageChange),
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Text(
              '$currentPage / $pages',
              style: AppTheme.subhead.copyWith(
                color: context.colorScheme.primary,
              ),
            ),
          ),
        ),
        const Spacer(),
        _PageButton(
          label: '下一页',
          onPressed: currentPage >= pages
              ? null
              : () => onPageChange(currentPage + 1),
        ),
      ],
    );

    return isSliver ?? true
        ? SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: 12,
                horizontal: AppTheme.pagePadding,
              ),
              child: child,
            ),
          )
        : child;
  }

  void showPageSelector(
    BuildContext context,
    int pages,
    Function(int page) onSubmit,
  ) async {
    String res = "";
    await showDialog(
      context: context,
      builder: (dialogContext) {
        var controller = TextEditingController();
        return AlertDialog(
          title: const Text('页面跳转', style: AppTheme.title),
          content: SizedBox(
            width: 300,
            child: TextField(
              autofocus: true,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                border: const OutlineInputBorder(),
                labelText: "页码",
                suffixText: "输入范围: 1-${pages.toString()}",
              ),
              controller: controller,
              onSubmitted: (s) {
                res = s;
                context.pop();
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => context.pop(),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () {
                res = controller.text;
                context.pop();
              },
              child: const Text('跳转'),
            ),
          ],
        );
      },
    );
    if (int.tryParse(res) != null) {
      int i = int.parse(res);
      if (i > 0 && i <= pages) {
        onSubmit(i);
        return;
      }
    }
    if (res != "") {
      Future.delayed(const Duration(milliseconds: 500), () {
        Toast.show(message: '跳转页码不正确');
      });
    }
  }
}

/// iOS 文字按钮。主色文字，禁用态降到三级灰，无背景无边框。
class _PageButton extends StatelessWidget {
  const _PageButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final isDark = context.brightness == Brightness.dark;
    final enabled = onPressed != null;
    return GestureDetector(
      onTap: onPressed,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Text(
          label,
          style: AppTheme.subhead.copyWith(
            color: enabled
                ? context.colorScheme.primary
                : (isDark ? AppTheme.darkTertiaryLabel : AppTheme.tertiaryLabel),
          ),
        ),
      ),
    );
  }
}
