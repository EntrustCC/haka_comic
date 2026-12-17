import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:cc_comic/theme/app_theme.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/services.dart';

/// 列表采用无限滚动；页码栏仅用于保留原有的页码与自定义分页行为。
class ComicsPagingBar extends StatefulWidget {
  const ComicsPagingBar({
    super.key,
    required this.currentPage,
    required this.pages,
    required this.enabled,
    required this.onPageChange,
    this.inset = false,
  });

  final int currentPage;
  final int pages;
  final bool enabled;
  final ValueChanged<int> onPageChange;
  final bool inset;

  @override
  State<ComicsPagingBar> createState() => _ComicsPagingBarState();
}

class _ComicsPagingBarState extends State<ComicsPagingBar> {
  static const _iosUi = MethodChannel('cc_comic/ios_ui');
  bool _choosingPage = false;

  @override
  Widget build(BuildContext context) {
    final currentPage = widget.currentPage;
    final pages = widget.pages;
    final enabled = widget.enabled;
    final inset = widget.inset;
    final canJump = enabled && pages > 1;
    final primary = CupertinoTheme.of(context).primaryColor;
    final disabled = CupertinoColors.tertiaryLabel.resolveFrom(context);

    return Container(
      constraints: const BoxConstraints(minHeight: 44),
      decoration: BoxDecoration(
        color: CupertinoColors.secondarySystemGroupedBackground.resolveFrom(
          context,
        ),
        borderRadius: inset ? BorderRadius.circular(12) : null,
        border: inset
            ? Border.all(
                color: CupertinoColors.separator.resolveFrom(context),
                width: AppTheme.hairline,
              )
            : Border(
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
              onTap: () => widget.onPageChange(currentPage - 1),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Semantics(
                button: true,
                enabled: canJump,
                label: '第 $currentPage 页，共 $pages 页',
                hint: canJump ? '点按跳转页码' : null,
                excludeSemantics: true,
                onTap: canJump ? _showPagePicker : null,
                child: CupertinoButton(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(44, 44),
                  onPressed: canJump ? _showPagePicker : null,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          '$currentPage / $pages',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color:
                                (inset
                                        ? CupertinoColors.label
                                        : CupertinoColors.secondaryLabel)
                                    .resolveFrom(context),
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      if (inset) ...[
                        const SizedBox(width: 6),
                        Icon(
                          CupertinoIcons.chevron_down,
                          size: 11,
                          color: primary,
                        ),
                      ],
                    ],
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
              onTap: () => widget.onPageChange(currentPage + 1),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showPagePicker() async {
    if (_choosingPage || !widget.enabled || widget.pages <= 1) return;
    _choosingPage = true;
    final current = widget.currentPage;
    final limit = widget.pages;
    try {
      int? page;
      if (Platform.isIOS || defaultTargetPlatform == TargetPlatform.iOS) {
        try {
          page = await _iosUi.invokeMethod<int>('pickPage', {
            'currentPage': current,
            'pages': limit,
            'dark': CupertinoTheme.brightnessOf(context) == Brightness.dark,
          });
        } on MissingPluginException {
          if (mounted) page = await _showFlutterPicker(current, limit);
        } on PlatformException catch (error) {
          if (mounted && error.code != 'dialog_busy') {
            page = await _showFlutterPicker(current, limit);
          }
        }
      } else {
        page = await _showFlutterPicker(current, limit);
      }
      if (!mounted ||
          !widget.enabled ||
          ModalRoute.isCurrentOf(context) == false ||
          widget.currentPage != current ||
          widget.pages != limit ||
          page == null ||
          page == current ||
          page < 1 ||
          page > widget.pages) {
        return;
      }
      widget.onPageChange(page);
    } finally {
      _choosingPage = false;
    }
  }

  Future<int?> _showFlutterPicker(int current, int limit) =>
      showCupertinoDialog<int>(
        context: context,
        builder: (_) => _PageNumberDialog(currentPage: current, pages: limit),
      );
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
        size: 17,
        color: enabled ? color : disabledColor,
        semanticLabel: semanticLabel,
      ),
    );
  }
}

class _PageNumberDialog extends StatefulWidget {
  const _PageNumberDialog({required this.currentPage, required this.pages});

  final int currentPage;
  final int pages;

  @override
  State<_PageNumberDialog> createState() => _PageNumberDialogState();
}

class _PageNumberDialogState extends State<_PageNumberDialog> {
  int? _page;

  int? _parse(String text) {
    final value = text.trim();
    if (!RegExp(r'^[0-9]+$').hasMatch(value)) return null;
    final page = int.tryParse(value);
    return page != null && page >= 1 && page <= widget.pages ? page : null;
  }

  void _submit(int? page) {
    if (page != null && ModalRoute.isCurrentOf(context) == true) {
      Navigator.of(context).pop(page);
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoAlertDialog(
      title: const Text('跳转到页码'),
      content: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            Text('当前第 ${widget.currentPage} 页，可输入 1–${widget.pages}'),
            Semantics(
              label: '页码',
              child: CupertinoTextField(
                autofocus: true,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.go,
                textAlign: TextAlign.center,
                placeholder: '输入页码',
                onChanged: (text) => setState(() => _page = _parse(text)),
                onSubmitted: (text) => _submit(_parse(text)),
              ),
            ),
          ],
        ),
      ),
      actions: [
        CupertinoDialogAction(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        CupertinoDialogAction(
          isDefaultAction: true,
          onPressed: _page == null ? null : () => _submit(_page),
          child: const Text('跳转'),
        ),
      ],
    );
  }
}
