import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:cc_comic/database/download_task_helper.dart';
import 'package:cc_comic/database/history_helper.dart';
import 'package:cc_comic/database/read_record_helper.dart';
import 'package:cc_comic/network/http.dart';
import 'package:cc_comic/network/models.dart';
import 'package:cc_comic/router/route_observer.dart';
import 'package:cc_comic/utils/log.dart';
import 'package:cc_comic/views/reader/state/comic_state.dart';
import 'package:cc_comic/widgets/ui_image.dart';

class HomeResumeCandidate {
  const HomeResumeCandidate(this.comic, this.record);

  final HistoryDoc comic;
  final ComicReadRecord record;

  (String, String, int) get position =>
      (comic.uid, record.chapterId, record.pageNo);
}

/// 浏览历史有顺序，但仅打开详情不等于读过；必须有可用的独立阅读记录。
Future<HomeResumeCandidate?> loadHomeResumeCandidate({
  required Future<List<HistoryDoc>> Function() loadHistory,
  required Future<ComicReadRecord?> Function(String id) loadRecord,
}) async {
  for (final comic in await loadHistory()) {
    final record = await loadRecord(comic.uid);
    if (record != null &&
        record.cid == comic.uid &&
        record.chapterId.isNotEmpty &&
        record.pageNo >= 0) {
      return HomeResumeCandidate(comic, record);
    }
  }
  return null;
}

Future<ComicState?> prepareHomeResume(
  HomeResumeCandidate entry, {
  required Future<List<Chapter>> Function(String id) loadOfflineChapters,
  required Future<List<Chapter>> Function(String id) loadNetworkChapters,
}) async {
  ComicState? match(List<Chapter> chapters, ReaderType type) {
    final saved = chapters
        .where((item) => item.id == entry.record.chapterId)
        .firstOrNull;
    if (saved == null) return null;
    return ComicState(
      id: entry.comic.uid,
      title: entry.comic.title,
      chapters: [...chapters]..sort((a, b) => a.order.compareTo(b.order)),
      chapter: saved,
      pageNo: entry.record.pageNo,
      type: type,
    );
  }

  try {
    final local = match(
      await loadOfflineChapters(entry.comic.uid),
      ReaderType.local,
    );
    if (local != null) return local;
  } catch (error, stack) {
    Log.e('Resolve local resume failed', error: error, stackTrace: stack);
  }
  return match(await loadNetworkChapters(entry.comic.uid), ReaderType.network);
}

Future<HomeResumeCandidate?> _loadRecent() => loadHomeResumeCandidate(
  loadHistory: () => HistoryHelper().query(1),
  loadRecord: ReadRecordHelper().query,
);

Future<ComicState?> _resolveResume(HomeResumeCandidate candidate) =>
    prepareHomeResume(
      candidate,
      loadOfflineChapters: (id) async =>
          (await DownloadTaskHelper().getDownloadChapters(
            id,
            completedOnly: true,
          )).map((chapter) => chapter.toChapter()).toList(),
      loadNetworkChapters: fetchChapters,
    );

class HomeResumePresentation {
  const HomeResumePresentation({
    required this.entry,
    required this.opening,
    required this.failed,
    required this.resume,
    required this.details,
    required this.refresh,
  });

  final HomeResumeCandidate? entry;
  final bool opening;
  final bool failed;
  final Future<void> Function() resume;
  final Future<void> Function() details;
  final Future<void> Function() refresh;
}

class ContinueReadingSection extends StatefulWidget {
  const ContinueReadingSection({
    super.key,
    this.load = _loadRecent,
    this.prepare = _resolveResume,
    this.changes,
    this.builder,
  });

  final Future<HomeResumeCandidate?> Function() load;
  final Future<ComicState?> Function(HomeResumeCandidate) prepare;
  final Listenable? changes;
  final Widget Function(BuildContext, HomeResumePresentation)? builder;

  @override
  State<ContinueReadingSection> createState() => _ContinueReadingSectionState();
}

class _ContinueReadingSectionState extends State<ContinueReadingSection>
    with RouteAware {
  late final _changes =
      widget.changes ?? Listenable.merge([HistoryHelper(), ReadRecordHelper()]);
  ModalRoute<void>? _route;
  HomeResumeCandidate? _entry;
  int _loadRequest = 0;
  int _openRequest = 0;
  bool _opening = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _changes.addListener(_refreshIfVisible);
    unawaited(_refresh());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of<void>(context);
    if (_route == route) return;
    routeObserver.unsubscribe(this);
    _route = route;
    if (route != null) routeObserver.subscribe(this, route);
  }

  @override
  void didPopNext() => unawaited(_refresh());

  void _refreshIfVisible() {
    if (_route?.isCurrent != false) unawaited(_refresh());
  }

  Future<void> _refresh() async {
    final request = ++_loadRequest;
    try {
      final entry = await widget.load();
      if (!mounted || request != _loadRequest) return;
      setState(() {
        if (entry?.position != _entry?.position) {
          ++_openRequest;
          _opening = false;
          _failed = false;
        }
        _entry = entry;
      });
    } catch (error, stack) {
      Log.e('Load home resume failed', error: error, stackTrace: stack);
    }
  }

  String _detailRoute(HomeResumeCandidate entry) =>
      '/details/${Uri.encodeComponent(entry.comic.uid)}';

  Future<void> _resume(HomeResumeCandidate entry) async {
    if (_opening || _entry?.position != entry.position) return;
    final request = ++_openRequest;
    setState(() {
      _opening = true;
      _failed = false;
    });
    try {
      final resolved = await widget.prepare(entry);
      if (!mounted || request != _openRequest || _route?.isCurrent == false) {
        return;
      }
      if (resolved == null) {
        await context.push(_detailRoute(entry));
      } else {
        await context.push('/reader', extra: resolved);
      }
    } catch (error, stack) {
      Log.e('Resume from home failed', error: error, stackTrace: stack);
      if (mounted && request == _openRequest) setState(() => _failed = true);
    } finally {
      if (mounted && request == _openRequest) setState(() => _opening = false);
    }
  }

  @override
  void dispose() {
    _changes.removeListener(_refreshIfVisible);
    routeObserver.unsubscribe(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entry = _entry;
    if (widget.builder case final builder?) {
      return builder(
        context,
        HomeResumePresentation(
          entry: entry,
          opening: _opening,
          failed: _failed,
          resume: () async {
            if (entry != null) await _resume(entry);
          },
          details: () async {
            if (entry != null &&
                mounted &&
                _entry?.position == entry.position &&
                _route?.isCurrent != false) {
              await context.push(_detailRoute(entry));
            }
          },
          refresh: _refresh,
        ),
      );
    }
    if (entry == null) return const SizedBox.shrink();
    final label = '第 ${entry.record.pageNo + 1} 页';
    final chapter = entry.record.chapterTitle.trim();
    final progress = chapter.isEmpty ? label : '$chapter · $label';
    final action = _opening
        ? '正在打开…'
        : _failed
        ? '点按重试'
        : '继续阅读';
    final onTap = _opening ? null : () => unawaited(_resume(entry));
    final theme = CupertinoTheme.of(context);
    final primary = CupertinoDynamicColor.resolve(theme.primaryColor, context);
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    final thumb = entry.comic.thumb;
    final clip = BorderRadius.circular(9);
    final cover = SizedBox(
      width: 68,
      height: 96,
      child: ClipRRect(
        borderRadius: clip,
        child: thumb.fileServer.isEmpty || thumb.path.isEmpty
            ? ColoredBox(
                color: CupertinoColors.tertiarySystemFill.resolveFrom(context),
                child: Icon(CupertinoIcons.book_fill, color: secondary),
              )
            : UiImage(
                url: thumb.url,
                cacheKey: thumb.cacheKey,
                cacheWidth: 136,
              ),
      ),
    );
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          entry.comic.title,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.textStyle.copyWith(
            fontSize: 21,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 5),
        Text(progress, style: TextStyle(fontSize: 15, color: secondary)),
        const SizedBox(height: 9),
        Row(
          children: [
            if (_opening)
              const CupertinoActivityIndicator()
            else
              Icon(
                _failed ? CupertinoIcons.refresh : CupertinoIcons.play_fill,
                size: 14,
                color: primary,
              ),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                action,
                style: TextStyle(color: primary, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ],
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            enabled: onTap != null,
            label: '$action，${entry.comic.title}，$progress',
            liveRegion: _opening || _failed,
            excludeSemantics: true,
            onTap: onTap,
            child: CupertinoButton(
              padding: const EdgeInsets.all(16),
              minimumSize: const Size(44, 44),
              color: CupertinoColors.secondarySystemGroupedBackground
                  .resolveFrom(context),
              disabledColor: CupertinoColors.secondarySystemGroupedBackground
                  .resolveFrom(context),
              borderRadius: BorderRadius.circular(20),
              onPressed: onTap,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final stack =
                      constraints.maxWidth < 300 &&
                      MediaQuery.textScalerOf(context).scale(17) >= 28;
                  if (stack) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [cover, const SizedBox(height: 12), details],
                    );
                  }
                  return Row(
                    children: [
                      cover,
                      const SizedBox(width: 14),
                      Expanded(child: details),
                    ],
                  );
                },
              ),
            ),
          ),
          if (_failed)
            CupertinoButton(
              alignment: Alignment.centerLeft,
              minimumSize: const Size(44, 44),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              onPressed: () => context.push(_detailRoute(entry)),
              child: const Text('查看漫画详情'),
            ),
        ],
      ),
    );
  }
}
