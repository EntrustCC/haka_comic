import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';
import 'package:cc_comic/theme/app_theme.dart';
import 'package:cc_comic/utils/extension.dart';
import 'package:cc_comic/views/reader/providers/list_state_provider.dart';
import 'package:cc_comic/views/reader/providers/reader_provider.dart';
import 'package:cc_comic/views/reader/widgets/reader_sheets.dart';
import 'package:cc_comic/views/reader/widgets/ios_reader_bottom.dart';
import 'package:cc_comic/widgets/deferred_blur.dart';
import 'package:provider/provider.dart';

enum _SliderVisibility { hidden, visible }

/// 仅在工具栏展开后挂载滑块，避免离屏提示和无障碍焦点。
class ReaderBottom extends StatefulWidget {
  const ReaderBottom({super.key});

  @override
  State<ReaderBottom> createState() => _ReaderBottomState();
}

class _ReaderBottomState extends State<ReaderBottom>
    with TickerProviderStateMixin {
  final _preview = ValueNotifier<int?>(null);

  late final ReaderProvider _reader;
  @override
  void initState() {
    super.initState();
    _reader = context.reader;
  }

  @override
  void dispose() {
    _reader.stopPageTurn(notify: false);
    _preview.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final count = context.selector((p) => p.pageCount);
    final visible = context.selector((p) => p.showToolbar) && count > 0;
    final auto = context.selector((p) => p.isPageTurning);
    final sheetPresented = context.stateSelector((p) => p.readerPanelPresented);
    if ((!visible || auto) && _preview.value != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _preview.value = null;
      });
    }
    final wide = context.width > 600;
    final floating = wide || usesIosReaderMaterial;
    final inset = usesIosReaderMaterial ? 12.0 : 0.0;
    final compact = context.height < 460;
    final bottomInset = context.bottom;
    final font = MediaQuery.textScalerOf(context).scale(13);
    final native = Platform.isIOS && !auto;
    final geometry = ReaderBottomGeometry(
      width: wide
          ? 540
          : context.width - context.left - context.right - inset * 2,
      textScale: MediaQuery.textScalerOf(context).scale(17) / 17,
      pages: count,
    );
    final height = native
        ? geometry.height
        : (compact ? 108.0 : 148.0) + (font - 13).clamp(0.0, 18.0) * 2;
    final shown = floating ? bottomInset + 8 : 0.0;
    final total = height + (floating ? 0 : bottomInset);
    final colors = context.colorScheme;
    // Swift views do not stay mounted under reader sheets (either Flutter or UIKit).
    final ready =
        visible && !sheetPresented && ModalRoute.isCurrentOf(context) != false;
    final bar = native
        ? (ready
              ? IosReaderBottom(
                  geometry: geometry,
                  vsync: this,
                  actionContext: context,
                )
              : const SizedBox.expand())
        : DeferredBlur(
            active: visible,
            suppressPlatformView: sheetPresented,
            borderRadius: floating
                ? BorderRadius.circular(26)
                : BorderRadius.zero,
            child: Container(
              padding: EdgeInsets.fromLTRB(
                12,
                4,
                12,
                floating ? 4 : bottomInset + 4,
              ),
              decoration: usesIosReaderMaterial
                  ? null
                  : BoxDecoration(
                      border: Border(
                        top: BorderSide(
                          color: colors.outlineVariant,
                          width: AppTheme.hairline,
                        ),
                      ),
                    ),
              child: auto
                  ? _autoControls(context)
                  : _controls(context, compact),
            ),
          );
    return TweenAnimationBuilder<double>(
      tween: Tween(end: visible ? shown : -total),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 230),
      curve: Curves.easeOutCubic,
      child: wide
          ? Center(
              child: SizedBox(width: 540, height: total, child: bar),
            )
          : bar,
      builder: (context, bottom, child) => Positioned(
        bottom: bottom,
        left: context.left + inset,
        right: context.right + inset,
        height: total,
        child: IgnorePointer(
          ignoring: !visible,
          child: ExcludeSemantics(
            excluding: !visible,
            child: Provider<_SliderVisibility>.value(
              value: visible && bottom == shown
                  ? _SliderVisibility.visible
                  : _SliderVisibility.hidden,
              child: child!,
            ),
          ),
        ),
      ),
    );
  }

  Widget _slider(Widget child) => Consumer<_SliderVisibility>(
    builder: (_, visibility, slider) => visibility == _SliderVisibility.visible
        ? slider!
        : const SizedBox(height: 40),
    child: child,
  );

  Widget _controls(BuildContext context, bool compact) {
    final first = context.selector((p) => p.isFirstChapter);
    final last = context.selector((p) => p.isLastChapter);
    final colors = context.colorScheme;
    final progress = _slider(PageSlider(preview: _preview));
    final pages = _PageLabel(preview: _preview);
    Widget chapter(bool next) {
      final enabled = next ? !last : !first;
      final title = next ? '下一章' : '上一章';
      final icon = next
          ? CupertinoIcons.forward_end
          : CupertinoIcons.backward_end;
      void changeChapter() {
        final reader = context.reader;
        reader.hideToolbar();
        next ? reader.goNext() : reader.goPrevious();
      }

      if (compact ||
          context.width - context.left - context.right <
              (usesIosReaderMaterial ? 379 : 355) ||
          MediaQuery.textScalerOf(context).scale(14) > 18) {
        return IconButton(
          tooltip: title,
          icon: Icon(icon, size: 21),
          color: colors.primary,
          onPressed: enabled ? changeChapter : null,
        );
      }
      return TextButton(
        onPressed: enabled ? changeChapter : null,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!next) Icon(icon, size: 18),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: Text(title, style: const TextStyle(fontSize: 15)),
            ),
            if (next) Icon(icon, size: 18),
          ],
        ),
      );
    }

    return Column(
      children: [
        SizedBox(
          height: 48,
          child: Row(
            children: [
              chapter(false),
              if (compact) ...[
                Expanded(flex: 3, child: progress),
                Flexible(flex: 2, child: pages),
              ] else
                Expanded(child: Center(child: pages)),
              chapter(true),
            ],
          ),
        ),
        if (!compact) SizedBox(height: 36, child: progress),
        Expanded(
          child: Row(
            children: [
              _Tool(
                icon: CupertinoIcons.list_bullet,
                label: '目录',
                onTap: () => showChapters(context),
              ),
              _Tool(
                icon: CupertinoIcons.slider_horizontal_3,
                label: '设置',
                hint: '阅读设置',
                onTap: () => showReaderSettings(context),
              ),
              _Tool(
                icon: CupertinoIcons.ellipsis,
                label: '更多',
                hint: '更多阅读工具',
                onTap: () => showReaderTools(context, this),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _autoControls(BuildContext context) {
    final smooth = context.selector((p) => p.isSmoothScroll);
    final interval = context.selector((p) => p.interval);
    final speed = context.selector((p) => p.scrollSpeed);
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        Row(
          children: [
            Text(smooth ? '速度' : '间隔'),
            Expanded(
              child: _slider(
                Slider(
                  min: smooth ? .5 : 2.0,
                  max: smooth ? 10.0 : 60.0,
                  divisions: smooth ? 19 : 58,
                  value: smooth ? speed : interval.toDouble(),
                  semanticFormatterCallback: (v) =>
                      smooth ? v.toStringAsFixed(1) : '${v.round()} 秒',
                  onChanged: (v) => smooth
                      ? context.reader.updateScrollSpeed(v)
                      : context.reader.updateInterval(v.round()),
                ),
              ),
            ),
            Text(smooth ? speed.toStringAsFixed(1) : '$interval 秒'),
          ],
        ),
        Expanded(
          child: Row(
            children: [
              _Tool(
                icon: CupertinoIcons.stop_fill,
                label: '结束',
                hint: '结束自动阅读',
                horizontal: true,
                onTap: context.reader.stopPageTurn,
              ),
              _Tool(
                icon: CupertinoIcons.play_fill,
                label: '继续',
                hint: '继续自动阅读',
                horizontal: true,
                onTap: context.reader.hideToolbar,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Tool extends StatelessWidget {
  const _Tool({
    required this.icon,
    required this.label,
    required this.onTap,
    this.hint,
    this.horizontal = false,
  });
  final IconData icon;
  final String label;
  final String? hint;
  final VoidCallback onTap;
  final bool horizontal;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final radius = BorderRadius.circular(14);
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
        child: Semantics(
          button: true,
          label: hint ?? label,
          onTap: onTap,
          excludeSemantics: true,
          child: Material(
            color: Colors.transparent,
            shape: RoundedRectangleBorder(borderRadius: radius),
            child: InkWell(
              borderRadius: radius,
              onTap: onTap,
              child: SizedBox.expand(
                child: Flex(
                  direction: horizontal ? Axis.horizontal : Axis.vertical,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: 21, color: colors.onSurfaceVariant),
                    SizedBox(width: horizontal ? 8 : 0, height: 3),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.subhead.copyWith(
                          fontSize: horizontal ? 16 : 13,
                          color: colors.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PageLabel extends StatelessWidget {
  const _PageLabel({required this.preview});
  final ValueNotifier<int?> preview;

  @override
  Widget build(BuildContext context) {
    final index = context.selector((p) => p.pageNo);
    final total = context.selector((p) => p.images.length);
    context.selector((p) => p.readMode.isDoublePage);
    return ValueListenableBuilder<int?>(
      valueListenable: preview,
      builder: (context, pending, _) {
        final range = context.reader.pageRange(pending ?? index);
        return TextButton(
          onPressed: total > 1 ? () => jumpToReaderPage(context) : null,
          style: TextButton.styleFrom(
            minimumSize: const Size(44, 44),
            padding: const EdgeInsets.symmetric(horizontal: 10),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '$range / $total',
              semanticsLabel:
                  '第 $range 页，共 $total 页${total > 1 ? "，跳转到指定页" : ""}',
              style: AppTheme.rowTitle.copyWith(
                fontWeight: FontWeight.w600,
                color: pending != null
                    ? context.colorScheme.primary
                    : context.colorScheme.onSurface,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        );
      },
    );
  }
}

class PageSlider extends StatefulWidget {
  const PageSlider({super.key, required this.preview});
  final ValueNotifier<int?> preview;

  @override
  State<PageSlider> createState() => _PageSliderState();
}

class _PageSliderState extends State<PageSlider> {
  bool _dragging = false;

  @override
  Widget build(BuildContext context) {
    final index = context.selector((p) => p.pageNo);
    final total = context.selector((p) => p.pageCount);
    if (total <= 1) return const SizedBox.shrink();
    return ValueListenableBuilder<int?>(
      valueListenable: widget.preview,
      builder: (context, pending, _) => SliderTheme(
        data: SliderTheme.of(context).copyWith(
          trackHeight: 4,
          tickMarkShape: SliderTickMarkShape.noTickMark,
          thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
        ),
        child: Slider(
          value: (pending ?? index).clamp(0, total - 1).toDouble(),
          max: (total - 1).toDouble(),
          divisions: total - 1,
          semanticFormatterCallback: (value) =>
              '第 ${context.reader.pageRange(value.round())} 页，共 ${context.reader.images.length} 页',
          onChangeStart: (_) => _dragging = true,
          onChanged: (value) {
            if (_dragging) {
              widget.preview.value = value.round();
            } else {
              context.reader.onSliderChanged(value.round());
            }
          },
          onChangeEnd: (value) {
            _dragging = false;
            widget.preview.value = null;
            context.reader.onSliderChanged(value.round());
          },
        ),
      ),
    );
  }
}
