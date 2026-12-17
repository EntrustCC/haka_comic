import 'package:cupertino_ui/cupertino_ui.dart'
    show
        CupertinoActionSheet,
        CupertinoActionSheetAction,
        CupertinoAlertDialog,
        CupertinoColors,
        CupertinoDialogAction,
        CupertinoIcons,
        CupertinoSearchTextField,
        CupertinoTextField,
        CupertinoTheme,
        showCupertinoDialog,
        showCupertinoModalPopup;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:cc_comic/network/models.dart';
import 'package:cc_comic/theme/app_theme.dart';
import 'package:cc_comic/utils/extension.dart';
import 'package:cc_comic/views/reader/providers/list_state_provider.dart';
import 'package:cc_comic/views/reader/providers/reader_provider.dart';
import 'package:cc_comic/views/reader/state/read_mode.dart';
import 'package:cc_comic/views/reader/widgets/ios_reader_chapters.dart';
import 'package:cc_comic/views/reader/widgets/ios_reader_settings.dart';
import 'package:cc_comic/views/reader/widgets/reader_settings.dart';
import 'package:cc_comic/widgets/toast.dart';
import 'package:provider/provider.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

Future<T?> _panel<T>(BuildContext context, Widget child) =>
    showModalBottomSheet<T>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 620),
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => FractionallySizedBox(heightFactor: .87, child: child),
    );

Future<void> showReaderSettings(BuildContext context) async {
  final reader = context.reader;
  final state = context.stateReader;
  if (state.readerPanelPresented) return;
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
    final dark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    var unavailable = false;
    state.settingsSheetPresented = true;
    try {
      // Remove reader UIKit platform views before the native sheet is presented.
      await WidgetsBinding.instance.endOfFrame;
      if (!context.mounted) return;
      await IosReaderSettings.present(
        ReaderSettingsModel(reader, state),
        dark: dark,
        disableAnimations: disableAnimations,
        isActive: () => context.mounted,
      );
    } on MissingPluginException {
      unavailable = true;
    } on PlatformException {
      unavailable = true;
    } finally {
      if (context.mounted) state.settingsSheetPresented = false;
    }
    if (unavailable && context.mounted) {
      await showCupertinoDialog<void>(
        context: context,
        builder: (dialog) => CupertinoAlertDialog(
          title: const Text('无法打开阅读设置'),
          content: const Text('原生设置面板未能打开，请稍后重试。'),
          actions: [
            CupertinoDialogAction(
              onPressed: () => Navigator.of(dialog).pop(),
              child: const Text('好'),
            ),
          ],
        ),
      );
    }
    return;
  }
  final navigator = Navigator.of(context);
  final localizations = MaterialLocalizations.of(context);
  final route = ModalBottomSheetRoute<void>(
    builder: (_) => FractionallySizedBox(
      heightFactor: .87,
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: reader),
          ChangeNotifierProvider.value(value: state),
        ],
        child: const ReaderSettings(),
      ),
    ),
    capturedThemes: InheritedTheme.capture(
      from: context,
      to: navigator.context,
    ),
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: true,
    barrierLabel: localizations.scrimLabel,
    barrierOnTapHint: localizations.scrimOnTapHint(
      localizations.bottomSheetLabel,
    ),
    modalBarrierColor: Theme.of(context).bottomSheetTheme.modalBarrierColor,
    backgroundColor: CupertinoColors.systemGroupedBackground.resolveFrom(
      context,
    ),
    constraints: const BoxConstraints(maxWidth: 620),
    clipBehavior: Clip.antiAlias,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
        ? AnimationStyle.noAnimation
        : null,
  );
  state.settingsSheetPresented = true;
  try {
    await navigator.push(route);
    // Pop resolves before the exit animation. Keep UIKit backdrops suspended
    // until the sheet actually leaves the overlay.
    await route.completed;
  } finally {
    if (context.mounted) state.settingsSheetPresented = false;
  }
}

Future<void> showChapters(BuildContext context) async {
  final reader = context.reader;
  Chapter? chapter;
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
    final state = context.stateReader;
    if (state.readerPanelPresented) return;
    final dark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    var unavailable = false;
    state.chapterSheetPresented = true;
    try {
      // Let Flutter remove its floating native backdrops before UIKit presents.
      await WidgetsBinding.instance.endOfFrame;
      if (!context.mounted) return;
      chapter = await IosReaderChapters.present(
        chapters: reader.chapters,
        current: reader.chapter,
        dark: dark,
        disableAnimations: disableAnimations,
      );
    } on MissingPluginException {
      unavailable = true;
    } on PlatformException {
      unavailable = true;
    } finally {
      if (context.mounted) state.chapterSheetPresented = false;
    }
    if (unavailable && context.mounted) {
      Toast.show(message: '无法打开章节目录，请重试');
    }
  } else {
    chapter = await pickChapter(
      context,
      chapters: reader.chapters,
      current: reader.chapter,
    );
  }
  if (!context.mounted || chapter == null) return;
  reader.hideToolbar();
  if (chapter.uid != reader.chapter.uid) reader.go(chapter);
}

Future<Chapter?> pickChapter(
  BuildContext context, {
  required List<Chapter> chapters,
  Chapter? current,
  bool newestFirst = false,
}) => _panel<Chapter>(
  context,
  ChapterSheet(chapters: chapters, current: current, newestFirst: newestFirst),
);

class ChapterSheet extends StatefulWidget {
  const ChapterSheet({
    super.key,
    required this.chapters,
    required this.current,
    this.newestFirst = false,
  });
  final List<Chapter> chapters;
  final Chapter? current;
  final bool newestFirst;

  @override
  State<ChapterSheet> createState() => _ChapterSheetState();
}

class _ChapterSheetState extends State<ChapterSheet> {
  String _query = '';
  late bool _reverse = widget.newestFirst;
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toLowerCase();
    final chapters = (_reverse ? widget.chapters.reversed : widget.chapters)
        .where(
          (chapter) =>
              chapter.title.toLowerCase().contains(query) ||
              chapter.order.toString() == query,
        )
        .toList();
    final current = chapters.indexWhere((c) => c.uid == widget.current?.uid);
    final colors = context.colorScheme;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        centerTitle: true,
        leading: IconButton(
          tooltip: _reverse ? '切换到正序' : '切换到倒序',
          icon: const Icon(CupertinoIcons.arrow_up_arrow_down),
          onPressed: () => setState(() => _reverse = !_reverse),
        ),
        title: Text('目录 · ${widget.chapters.length} 章', maxLines: 1),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('完成'),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            if (widget.chapters.length > 8)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: CupertinoSearchTextField(
                  controller: _search,
                  placeholder: '搜索章节名或序号',
                  onChanged: (value) => setState(() => _query = value),
                ),
              ),
            Expanded(
              child: chapters.isEmpty
                  ? const Center(child: Text('没有找到对应章节'))
                  : ScrollablePositionedList.builder(
                      key: ValueKey((_reverse, query)),
                      initialScrollIndex: current < 0 ? 0 : current,
                      initialAlignment: current > 1 ? .32 : 0,
                      padding: const EdgeInsets.only(bottom: 16),
                      itemCount: chapters.length,
                      itemBuilder: (context, index) {
                        final chapter = chapters[index];
                        final selected = index == current;
                        return Semantics(
                          selected: selected,
                          button: true,
                          child: InkWell(
                            onTap: () => Navigator.pop(context, chapter),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 12,
                              ),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 28,
                                    height: 24,
                                    child: selected
                                        ? Icon(
                                            CupertinoIcons.book,
                                            color: colors.primary,
                                            size: 20,
                                          )
                                        : null,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      chapter.title,
                                      style: AppTheme.rowTitle.copyWith(
                                        color: selected
                                            ? colors.primary
                                            : colors.onSurface,
                                        fontWeight: selected
                                            ? FontWeight.w600
                                            : FontWeight.w400,
                                      ),
                                    ),
                                  ),
                                  if (selected)
                                    Icon(
                                      CupertinoIcons.check_mark,
                                      color: colors.primary,
                                      size: 19,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<T?> _options<T>(
  BuildContext context,
  String title,
  Map<T, String> options, {
  T? current,
}) {
  return showCupertinoModalPopup<T>(
    context: context,
    builder: (sheet) => CupertinoActionSheet(
      title: Text(title),
      actions: [
        for (final option in options.entries)
          CupertinoActionSheetAction(
            onPressed: () => Navigator.pop(sheet, option.key),
            isDefaultAction: option.key == current,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (option.key == current) ...[
                  const Icon(CupertinoIcons.check_mark, size: 18),
                  const SizedBox(width: 8),
                ],
                Flexible(child: Text(option.value)),
              ],
            ),
          ),
      ],
      cancelButton: CupertinoActionSheetAction(
        onPressed: () => Navigator.pop(sheet),
        child: const Text('取消'),
      ),
    ),
  );
}

enum _ReaderTool { mode, autoRead }

Future<void> showReaderTools(BuildContext context, TickerProvider vsync) async {
  final tool = await _options(context, '更多阅读工具', const {
    _ReaderTool.mode: '阅读模式',
    _ReaderTool.autoRead: '自动阅读',
  });
  if (!context.mounted || tool == null) return;
  switch (tool) {
    case _ReaderTool.mode:
      await chooseReadingMode(context);
    case _ReaderTool.autoRead:
      await chooseAutoRead(context, vsync);
  }
}

Future<void> chooseReadingMode(BuildContext context) async {
  final reader = context.reader;
  final mode = await _options(context, '阅读模式', {
    for (final mode in ReadMode.values) mode: mode.displayName,
  }, current: reader.readMode);
  if (!context.mounted || mode == null || mode == reader.readMode) return;
  reader.readMode = mode;
  reader.hideToolbar();
}

Future<void> chooseAutoRead(BuildContext context, TickerProvider vsync) async {
  final reader = context.reader;
  final smooth = await _options(context, '自动阅读时，轻点画面即可暂停', {
    false: '定时翻页 · 每 ${reader.interval} 秒',
    if (reader.readMode.isVertical) true: '平滑滚动',
  });
  if (!context.mounted || smooth == null) return;
  if (smooth) {
    reader.startSmoothScroll(vsync);
  } else {
    reader.startPageTurn();
  }
  reader.hideToolbar();
}

Future<void> jumpToReaderPage(BuildContext context) async {
  final reader = context.reader;
  final count = reader.images.length;
  if (count <= 1) return;
  var input = '';
  final page = await showCupertinoDialog<int>(
    context: context,
    builder: (dialog) => StatefulBuilder(
      builder: (context, update) {
        final target = int.tryParse(input);
        final valid = target != null && target >= 1 && target <= count;
        void submit() {
          if (valid) Navigator.pop(dialog, target);
        }

        return CupertinoAlertDialog(
          title: const Text('跳转到指定页'),
          content: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Column(
              children: [
                CupertinoTextField(
                  autofocus: true,
                  placeholder: '页码 1–$count',
                  textAlign: TextAlign.center,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (text) => update(() => input = text),
                  onSubmitted: (_) => submit(),
                ),
                if (!valid && input.isNotEmpty) Text('请输入 1 到 $count 之间的页码'),
              ],
            ),
          ),
          actions: [
            CupertinoDialogAction(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('取消'),
            ),
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: valid ? submit : null,
              child: const Text('跳转'),
            ),
          ],
        );
      },
    ),
  );
  if (!context.mounted || page == null) return;
  reader.onSliderChanged(
    reader.readMode.isDoublePage ? (page - 1) ~/ 2 : page - 1,
  );
  reader.hideToolbar();
}
