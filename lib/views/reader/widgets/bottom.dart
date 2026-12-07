import 'package:haka_comic/views/reader/widgets/chapters_sheet.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show
        CupertinoButton,
        CupertinoColors,
        CupertinoIcons,
        CupertinoSlider,
        showCupertinoSheet;
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/views/reader/providers/reader_provider.dart';
import 'package:haka_comic/utils/extension.dart';
import 'package:haka_comic/utils/ui.dart';
import 'package:haka_comic/widgets/deferred_blur.dart';
import 'package:provider/provider.dart';

const kBottomBarHeight = 105.0;
const kBottomBarBottom = 15.0;

enum _SliderVisibility { hidden, visible }

/// 底部工具栏
class ReaderBottom extends StatefulWidget {
  const ReaderBottom({super.key});

  @override
  State<ReaderBottom> createState() => _ReaderBottomState();
}

class _ReaderBottomState extends State<ReaderBottom>
    with TickerProviderStateMixin {
  @override
  Widget build(BuildContext context) {
    final inset = context.bottom;
    final isM1 = UiMode.m1(context);
    final showToolbar = context.selector((p) => p.showToolbar);
    final shownBottom = isM1 ? 0.0 : kBottomBarBottom;
    final hiddenBottom = -(inset + kBottomBarHeight + shownBottom);
    final bar = DeferredBlur(
      active: showToolbar,
      borderRadius: isM1 ? BorderRadius.zero : BorderRadius.circular(28),
      child: Container(
        width: isM1 ? null : 550,
        decoration: BoxDecoration(
          color: CupertinoColors.systemBackground
              .resolveFrom(context)
              .withValues(alpha: 0.88),
          border: Border(
            top: BorderSide(
              color: CupertinoColors.separator.resolveFrom(context),
              width: 0.5,
            ),
          ),
        ),
        padding: isM1
            ? EdgeInsets.fromLTRB(12, 8, 12, inset)
            : const EdgeInsets.symmetric(horizontal: 35, vertical: 8),
        child: _buildContent(context),
      ),
    );
    return TweenAnimationBuilder<double>(
      tween: Tween(end: showToolbar ? shownBottom : hiddenBottom),
      duration: const Duration(milliseconds: 250),
      child: isM1 ? bar : RepaintBoundary(child: Center(child: bar)),
      builder: (context, bottom, child) => Positioned(
        bottom: bottom,
        left: 0,
        right: 0,
        height: kBottomBarHeight + (isM1 ? inset : 0),
        // Slider 的数值提示位于页面 Overlay。只在工具栏完全展开时挂载滑块，
        // 避免它被视口裁剪后，Windows 无障碍树仍收到提示节点的更新。
        child: Provider<_SliderVisibility>.value(
          value: showToolbar && bottom == shownBottom
              ? _SliderVisibility.visible
              : _SliderVisibility.hidden,
          child: child!,
        ),
      ),
    );
  }

  Widget _slider(Widget child) => Consumer<_SliderVisibility>(
    builder: (_, visibility, slider) => visibility == _SliderVisibility.visible
        ? slider!
        : const SizedBox(height: kMinInteractiveDimension),
    child: child,
  );

  Widget _buildContent(BuildContext context) {
    final isPageTurning = context.selector((p) => p.isPageTurning);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child: isPageTurning
          ? _buildPageTurnContent(context)
          : _buildCommonContent(context),
    );
  }

  Widget _buildCommonContent(BuildContext context) {
    final isFirstChapter = context.selector((p) => p.isFirstChapter);
    final isLastChapter = context.selector((p) => p.isLastChapter);

    final previousAction = isFirstChapter
        ? null
        : () {
            context.reader.goPrevious();
            context.reader.openOrCloseToolbar();
          };

    final nextAction = isLastChapter
        ? null
        : () {
            context.reader.goNext();
            context.reader.openOrCloseToolbar();
          };

    return Column(
      key: const ValueKey('common_toolbar'),
      children: [
        Row(
          children: [
            _ChapterButton(
              icon: CupertinoIcons.backward_end_fill,
              onPressed: previousAction,
            ),
            Expanded(child: _slider(const PageSlider())),
            _ChapterButton(
              icon: CupertinoIcons.forward_end_fill,
              onPressed: nextAction,
            ),
          ],
        ),
        Expanded(
          child: Row(
            spacing: 5,
            children: [
              _ReaderToolButton(
                onPressed: () {
                  final reader = context.reader;
                  showCupertinoSheet<void>(
                    context: context,
                    showDragHandle: true,
                    scrollableBuilder: (context, _) =>
                        ChangeNotifierProvider.value(
                          value: reader,
                          child: const ReaderChaptersSheet(),
                        ),
                  );
                  reader.openOrCloseToolbar();
                },
                tooltip: '章节',
                icon: const Icon(CupertinoIcons.list_bullet),
              ),
              _ReaderToolButton(
                onPressed: () {
                  context.reader.startPageTurn();
                  context.reader.openOrCloseToolbar();
                },
                tooltip: '定时翻页',
                icon: const Icon(CupertinoIcons.timer),
              ),
              if (context.selector((p) => p.readMode.isVertical))
                _ReaderToolButton(
                  onPressed: () {
                    context.reader.startSmoothScroll(this);
                    context.reader.openOrCloseToolbar();
                  },
                  tooltip: '平滑滚动',
                  icon: const Icon(CupertinoIcons.chevron_down),
                ),
              const Spacer(),
              const _PageCounter(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPageTurnContent(BuildContext context) {
    final isSmoothScroll = context.selector((p) => p.isSmoothScroll);
    return isSmoothScroll
        ? _buildSmoothScrollContent(context)
        : _buildTimerContent(context);
  }

  Widget _buildTimerContent(BuildContext context) {
    final interval = context.selector((p) => p.interval);
    return Column(
      key: const ValueKey('page_turn_toolbar'),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('间隔'),
            Expanded(
              child: _slider(
                CupertinoSlider(
                  value: interval.toDouble(),
                  min: 2,
                  max: 60,
                  divisions: 58,
                  onChanged: (v) => context.reader.updateInterval(v.round()),
                ),
              ),
            ),
            Text('$interval s'),
          ],
        ),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: () {
                  context.reader.stopPageTurn();
                  context.reader.openOrCloseToolbar();
                },
                child: const Text('关闭自动翻页'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSmoothScrollContent(BuildContext context) {
    final speed = context.selector((p) => p.scrollSpeed);
    return Column(
      key: const ValueKey('smooth_scroll_toolbar'),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('速度'),
            Expanded(
              child: _slider(
                CupertinoSlider(
                  value: speed,
                  min: 0.5,
                  max: 10.0,
                  divisions: 19,
                  onChanged: (v) => context.reader.updateScrollSpeed(v),
                ),
              ),
            ),
            Text('${speed.toStringAsFixed(1)}px'),
          ],
        ),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: () {
                  context.reader.stopPageTurn();
                  context.reader.openOrCloseToolbar();
                },
                child: const Text('关闭平滑滚动'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 章节切换按钮。
///
/// iOS 不用 filledTonal 那种灰底圆角块，改用纯图标 + 主色，
/// 与工具栏里的其他图标保持同一种语言。
class _ChapterButton extends StatelessWidget {
  const _ChapterButton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final tint = context.colorScheme.primary;
    final isDark = context.brightness == Brightness.dark;
    return CupertinoButton(
      padding: EdgeInsets.zero,
      onPressed: onPressed,
      child: SizedBox(
        width: 44,
        height: 44,
        child: Icon(
          icon,
          size: 24,
          color: enabled
              ? tint
              : (isDark ? AppTheme.darkTertiaryLabel : AppTheme.tertiaryLabel),
        ),
      ),
    );
  }
}

/// Slider
class PageSlider extends StatelessWidget {
  const PageSlider({super.key});

  @override
  Widget build(BuildContext context) {
    final value = context.selector((p) => p.pageNo);

    final total = context.selector((p) => p.pageCount);

    if (total <= 1) return const SizedBox.shrink();
    return Focus(
      canRequestFocus: false,
      descendantsAreFocusable: false,
      child: CupertinoSlider(
        value: clampDouble(value.toDouble(), 0, (total - 1).toDouble()),
        min: 0,
        max: (total - 1).toDouble(),
        divisions: total - 1,
        onChanged: (value) => context.reader.onSliderChanged(value.round()),
      ),
    );
  }
}

class _ReaderToolButton extends StatelessWidget {
  const _ReaderToolButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });
  final Widget icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: CupertinoButton(
      padding: EdgeInsets.zero,
      onPressed: onPressed,
      child: SizedBox.square(dimension: 44, child: icon),
    ),
  );
}

class _PageCounter extends StatelessWidget {
  const _PageCounter();

  @override
  Widget build(BuildContext context) {
    final current = context.selector((p) => p.pageNo);
    final total = context.selector((p) => p.pageCount);
    if (total == 0) return const SizedBox.shrink();
    return Text(
      '${current + 1} / $total',
      style: TextStyle(
        fontSize: 13,
        color: CupertinoColors.secondaryLabel.resolveFrom(context),
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}
