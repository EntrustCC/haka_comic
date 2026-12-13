import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:haka_comic/theme/app_theme.dart';

/// 列表采用无限滚动；页码栏仅用于保留原有的页码与自定义分页行为。
class ComicsPagingBar extends StatelessWidget {
  const ComicsPagingBar({
    super.key,
    required this.currentPage,
    required this.pages,
    required this.enabled,
    required this.onPageChange,
  });

  final int currentPage;
  final int pages;
  final bool enabled;
  final ValueChanged<int> onPageChange;

  @override
  Widget build(BuildContext context) {
    final primary = CupertinoTheme.of(context).primaryColor;
    final disabled = CupertinoColors.tertiaryLabel.resolveFrom(context);

    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: CupertinoColors.secondarySystemGroupedBackground.resolveFrom(
          context,
        ),
        border: Border(
          bottom: BorderSide(
            color: CupertinoColors.separator.resolveFrom(context),
            width: AppTheme.hairline,
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          children: [
            _PagingButton(
              icon: CupertinoIcons.chevron_left,
              semanticLabel: '上一页',
              enabled: enabled && currentPage > 1,
              color: primary,
              disabledColor: disabled,
              onTap: () => onPageChange(currentPage - 1),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: CupertinoButton(
                padding: EdgeInsets.zero,
                minimumSize: const Size(44, 44),
                onPressed: enabled ? () => _showPagePicker(context) : null,
                child: Semantics(
                  button: true,
                  label: '第 $currentPage 页，共 $pages 页',
                  hint: '点按跳转页码',
                  child: Text(
                    '$currentPage / $pages',
                    style: TextStyle(
                      color: CupertinoColors.secondaryLabel.resolveFrom(
                        context,
                      ),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),
            _PagingButton(
              icon: CupertinoIcons.chevron_right,
              semanticLabel: '下一页',
              enabled: enabled && currentPage < pages,
              color: primary,
              disabledColor: disabled,
              onTap: () => onPageChange(currentPage + 1),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showPagePicker(BuildContext context) async {
    final page = await showCupertinoModalPopup<int>(
      context: context,
      builder: (context) => _PagePicker(
        currentPage: currentPage,
        pages: pages,
      ),
    );
    if (page != null && page != currentPage) onPageChange(page);
  }
}

class _PagingButton extends StatelessWidget {
  const _PagingButton({
    required this.icon,
    required this.semanticLabel,
    required this.enabled,
    required this.color,
    required this.disabledColor,
    required this.onTap,
  });

  final IconData icon;
  final String semanticLabel;
  final bool enabled;
  final Color color;
  final Color disabledColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: const Size(44, 44),
      onPressed: enabled ? onTap : null,
      child: Icon(
        icon,
        size: 20,
        color: enabled ? color : disabledColor,
        semanticLabel: semanticLabel,
      ),
    );
  }
}

class _PagePicker extends StatefulWidget {
  const _PagePicker({required this.currentPage, required this.pages});

  final int currentPage;
  final int pages;

  @override
  State<_PagePicker> createState() => _PagePickerState();
}

class _PagePickerState extends State<_PagePicker> {
  late int _page = widget.currentPage;

  @override
  Widget build(BuildContext context) {
    final height = math.min(360.0, MediaQuery.sizeOf(context).height * 0.5);
    return Container(
      height: height,
      padding: const EdgeInsets.only(top: 8),
      decoration: BoxDecoration(
        color: CupertinoColors.secondarySystemGroupedBackground.resolveFrom(
          context,
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            // 导航按钮固定在选择器上方，滚轮只负责选页。
            SizedBox(
              height: 48,
              child: Row(
                children: [
                  Expanded(
                    child: CupertinoButton(
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('取消'),
                    ),
                  ),
                  const Text(
                    '跳转到页码',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                  ),
                  Expanded(
                    child: CupertinoButton(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      onPressed: () => Navigator.of(context).pop(_page),
                      child: const Text('完成'),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: CupertinoPicker(
                itemExtent: 40,
                scrollController: FixedExtentScrollController(
                  initialItem: widget.currentPage - 1,
                ),
                selectionOverlay: const CupertinoPickerDefaultSelectionOverlay(
                  capStartEdge: false,
                  capEndEdge: false,
                ),
                onSelectedItemChanged: (index) => _page = index + 1,
                children: [
                  for (var page = 1; page <= widget.pages; page++)
                    Center(
                      child: Text(
                        '$page',
                        style: const TextStyle(
                          fontSize: 20,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
