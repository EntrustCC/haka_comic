import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/widgets/toast.dart';

class PageSelector extends StatefulWidget {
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
  State<PageSelector> createState() => _PageSelectorState();
}

class _PageSelectorState extends State<PageSelector> {
  final _pageController = TextEditingController();

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Widget child = Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        border: Border.symmetric(
          horizontal: BorderSide(
            color: CupertinoColors.separator.resolveFrom(context),
            width: AppTheme.hairline,
          ),
        ),
      ),
      child: Row(
        children: [
          _PageButton(
            icon: CupertinoIcons.back,
            label: '上一页',
            onPressed: widget.currentPage <= 1
                ? null
                : () => widget.onPageChange(widget.currentPage - 1),
          ),
          const Spacer(),
          // iOS 里"当前状态"是纯文字，不做成按钮外观。
          GestureDetector(
            onTap: () =>
                showPageSelector(context, widget.pages, widget.onPageChange),
            behavior: HitTestBehavior.opaque,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Center(
                child: Text(
                  '${widget.currentPage} / ${widget.pages}',
                  style: AppTheme.caption.copyWith(
                    color: CupertinoColors.secondaryLabel.resolveFrom(context),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          ),
          const Spacer(),
          _PageButton(
            icon: CupertinoIcons.forward,
            iconAfter: true,
            label: '下一页',
            onPressed: widget.currentPage >= widget.pages
                ? null
                : () => widget.onPageChange(widget.currentPage + 1),
          ),
        ],
      ),
    );

    return widget.isSliver ?? true ? SliverToBoxAdapter(child: child) : child;
  }

  void showPageSelector(
    BuildContext context,
    int pages,
    Function(int page) onSubmit,
  ) async {
    final res = await showCupertinoDialog<String>(
      context: context,
      builder: (dialogContext) => CupertinoAlertDialog(
        title: const Text('页面跳转'),
        content: Padding(
          padding: const EdgeInsets.only(top: 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CupertinoTextField(
                autofocus: true,
                keyboardType: TextInputType.number,
                placeholder: '页码',
                controller: _pageController,
                textAlign: TextAlign.center,
                onSubmitted: (value) => dialogContext.pop(value),
              ),
              const SizedBox(height: 8),
              Text('输入范围：1–$pages'),
            ],
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => dialogContext.pop(),
            child: const Text('取消'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => dialogContext.pop(_pageController.text),
            child: const Text('跳转'),
          ),
        ],
      ),
    );
    _pageController.clear();
    final page = int.tryParse(res ?? '');
    if (page != null && page > 0 && page <= pages) {
      onSubmit(page);
    } else if (res?.isNotEmpty == true) {
      Toast.show(message: '跳转页码不正确');
    }
  }
}

class _PageButton extends StatelessWidget {
  const _PageButton({
    required this.label,
    required this.onPressed,
    required this.icon,
    this.iconAfter = false,
  });

  final String label;
  final IconData icon;
  final bool iconAfter;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final color = enabled
        ? CupertinoTheme.of(context).primaryColor
        : CupertinoColors.tertiaryLabel.resolveFrom(context);
    return GestureDetector(
      onTap: onPressed,
      behavior: HitTestBehavior.opaque,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Row(
          spacing: 3,
          children: [
            if (!iconAfter) Icon(icon, size: 16, color: color),
            Text(label, style: AppTheme.caption.copyWith(color: color)),
            if (iconAfter) Icon(icon, size: 16, color: color),
          ],
        ),
      ),
    );
  }
}
