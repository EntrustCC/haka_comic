import 'dart:io';
import 'dart:math' show max;

import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoActivityIndicator, CupertinoIcons, showCupertinoSheet;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:cc_comic/database/history_helper.dart';
import 'package:cc_comic/database/read_record_helper.dart';
import 'package:cc_comic/network/http.dart';
import 'package:cc_comic/network/models.dart';
import 'package:cc_comic/router/aware_page_wrapper.dart';
import 'package:cc_comic/theme/app_theme.dart';
import 'package:cc_comic/utils/log.dart';
import 'package:cc_comic/utils/request/request.dart';
import 'package:cc_comic/views/comic_details/chapters_list.dart';
import 'package:cc_comic/views/comic_details/comic_actions.dart';
import 'package:cc_comic/views/comic_details/details_info.dart';
import 'package:cc_comic/views/comic_details/description_box.dart';
import 'package:cc_comic/views/comic_details/header_info.dart';
import 'package:cc_comic/views/comic_details/local_folders.dart';
import 'package:cc_comic/views/comic_details/read_buttons.dart';
import 'package:cc_comic/views/comic_details/comment_preview.dart';
import 'package:cc_comic/views/comments/comments.dart';
import 'package:cc_comic/views/comments/comment_list.dart';
import 'package:cc_comic/views/comments/comment_tile.dart';
import 'package:cc_comic/widgets/ios/ios_skeleton.dart';
import 'package:cc_comic/widgets/ios/ios_dialogs.dart';
import 'package:cc_comic/views/comic_details/recommendation.dart';
import 'package:cc_comic/views/comic_details/title_box.dart';
import 'package:cc_comic/views/reader/state/comic_state.dart';
import 'package:cc_comic/widgets/error_page.dart';
import 'package:cc_comic/widgets/toast.dart';

class ComicDetails extends StatefulWidget {
  const ComicDetails({super.key, required this.id});

  final String id;

  @override
  State<ComicDetails> createState() => _ComicDetailsState();
}

class _ComicDetailsState extends State<ComicDetails> with RequestMixin {
  CommentBatch? _preview;
  bool? _liked;
  int _previewRequest = 0;
  final _hisHelper = HistoryHelper();

  /// 漫画详情
  late final handler = fetchComicDetails.useRequest(
    defaultParams: widget.id,
    onSuccess: (data, _) {
      Log.i('Fetch comic details', data);
      _hisHelper.insert(data.comic);
      if (mounted &&
          data.comic.allowComment &&
          (data.comic.totalComments ?? data.comic.commentsCount) > 0) {
        _loadPreview();
      }
    },
    onError: (e, _) {
      Log.e('Fetch comic details error', error: e);
    },
  );

  /// 漫画章节
  late final chaptersHandler = fetchChapters.useRequest(
    defaultParams: widget.id,
    onSuccess: (data, _) {
      Log.i('Fetch chapters success', data);
      // 哔咔最新的排在最前面
      _chapters = data.reversed.toList();
    },
    onError: (e, _) {
      Log.e('Fetch chapters error', error: e);
    },
  );

  late final postTrackHandler = postReadTrack.useRequest(
    manual: true,
    onSuccess: (_, p) {
      Log.i('Post read track success', p);
    },
    onError: (e, _) {
      Log.e('Post read track error', error: e);
    },
  );

  late final _firstIdHandler = _hisHelper.getFirstId.useRequest(
    onSuccess: (id) {
      Log.i('Query first comic id success', id);
      if (id == null || id == widget.id) return;
      postTrackHandler.run(ReadTrackPayload(fromId: id, toId: widget.id));
    },
    onError: (e) {
      Log.e('Query first comic id error', error: e);
    },
  );

  @override
  List<RequestHandler> registerHandler() => [
    handler,
    chaptersHandler,
    _firstIdHandler,
    postTrackHandler,
  ];

  final _showTitleNotifier = ValueNotifier(false);
  final _scrollController = ScrollController();
  final _scrollThreshold = 80.0;
  final _helper = ReadRecordHelper();

  // 阅读记录
  final ValueNotifier<ComicReadRecord?> _readRecordNotifier = ValueNotifier(
    null,
  );

  List<Chapter> _chapters = [];
  int _recordRequest = 0;

  void _handleScroll() {
    final currentScroll = _scrollController.offset;
    final shouldShow = currentScroll > _scrollThreshold;

    if (shouldShow != _showTitleNotifier.value) {
      _showTitleNotifier.value = shouldShow;
    }
  }

  Future<void> _updateReadRecord() async {
    final request = ++_recordRequest;
    try {
      final record = await _helper.query(widget.id);
      if (mounted && request == _recordRequest) {
        _readRecordNotifier.value = record;
      }
    } catch (error) {
      Log.e('Query comic reading position', error: error);
    }
  }

  @override
  void initState() {
    super.initState();

    _scrollController.addListener(_handleScroll);

    _updateReadRecord();

    _helper.addListener(_updateReadRecord);
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_handleScroll)
      ..dispose();

    _helper.removeListener(_updateReadRecord);
    _showTitleNotifier.dispose();
    _readRecordNotifier.dispose();

    super.dispose();
  }

  /// 进入阅读
  void _startRead({String? chapterId, int? pageNo}) {
    final data = handler.state.data?.comic;
    if (data == null || _chapters.isEmpty) return;

    final match = _chapters
        .where((chapter) => chapter.id == chapterId)
        .firstOrNull;
    final chapter = match ?? _chapters.first;
    context.push(
      '/reader',
      extra: ComicState(
        id: widget.id,
        title: data.title,
        chapters: _chapters,
        chapter: chapter,
        pageNo: match == null ? 0 : max(0, pageNo ?? 0),
      ),
    );
  }

  Future<void> _loadPreview() async {
    final request = ++_previewRequest;
    try {
      final data = await fetchComicComments(
        CommentsPayload(id: widget.id, page: 1),
      );
      if (mounted && request == _previewRequest) {
        _setPreview(commentBatch(data));
      }
    } catch (error) {
      // Keep the full discussion and composer reachable if the preview fails.
      Log.e('Fetch comment preview', error: error);
    }
  }

  void _setPreview(CommentBatch batch) {
    if (!mounted) return;
    _previewRequest++;
    setState(
      () => _preview = (
        items: batch.items.take(2).toList(),
        total: batch.total,
        pages: batch.pages,
      ),
    );
  }

  void _comments({bool write = false}) {
    final path = '/comments/${widget.id}';
    context.push(write ? '$path?write=1' : path, extra: _setPreview);
  }

  void _thread(CommentEntry entry) {
    final comment = entry.thread;
    if (comment == null) return;
    final ThreadLink link = (
      comment: comment,
      onTotal: (count) {
        final preview = _preview;
        if (!mounted ||
            preview == null ||
            preview.items.any(
              (item) => item.id == entry.id && item.replies == count,
            )) {
          return;
        }
        final items = [
          for (final item in preview.items)
            if (item.id == entry.id)
              CommentEntry.fromComment(comment, replyCount: count)
            else
              item,
        ];
        _setPreview((items: items, total: preview.total, pages: preview.pages));
      },
    );
    context.push('/comment_thread', extra: link);
  }

  Future<void> _copyTitle(String title) async {
    try {
      await Clipboard.setData(ClipboardData(text: title));
      if (mounted) Toast.show(message: '已复制标题');
    } on PlatformException {
      if (mounted) Toast.show(message: '复制失败，请重试');
    }
  }

  bool _folderOpen = false;

  Future<void> _chooseFolder(Comic comic) async {
    if (_folderOpen || !mounted || ModalRoute.isCurrentOf(context) == false) {
      return;
    }
    _folderOpen = true;
    try {
      if (Platform.isIOS) {
        await showCupertinoSheet<void>(
          context: context,
          showDragHandle: true,
          // 详情页包含原生菜单和阅读按钮，转场不能把它们单独截图。
          hasPlatformViews: true,
          scrollableBuilder: (sheet, controller) => Material(
            color: Theme.of(sheet).colorScheme.surface,
            child: LocalFolders(comic: comic, scrollController: controller),
          ),
        );
      } else {
        await showModalBottomSheet<void>(
          context: context,
          useSafeArea: true,
          isScrollControlled: true,
          showDragHandle: true,
          constraints: const BoxConstraints(maxWidth: 620),
          builder: (_) => FractionallySizedBox(
            heightFactor: .75,
            child: LocalFolders(comic: comic),
          ),
        );
      }
    } finally {
      _folderOpen = false;
    }
  }

  bool _confirmingRestart = false;

  Future<void> _restartReading() async {
    if (_confirmingRestart || _validRecord(_readRecordNotifier.value) == null) {
      return;
    }
    _confirmingRestart = true;
    try {
      final confirmed = await IosDialogs.confirm(
        context,
        title: '从头开始阅读？',
        message: '从第一章开始，继续读下去会更新原来的阅读进度。',
        confirmLabel: '从头开始',
      );
      if (confirmed && mounted && ModalRoute.isCurrentOf(context) != false) {
        _startRead();
      }
    } on PlatformException {
      if (mounted) Toast.show(message: '暂时无法打开，请重试');
    } finally {
      _confirmingRestart = false;
    }
  }

  ComicReadRecord? _validRecord(ComicReadRecord? record) {
    if (record == null || record.cid != widget.id || record.pageNo < 0) {
      return null;
    }
    final chapter = _chapters
        .where((chapter) => chapter.id == record.chapterId)
        .firstOrNull;
    if (chapter == null) return null;
    if (chapter.title.isEmpty || chapter.title == record.chapterTitle) {
      return record;
    }
    return ComicReadRecord(
      cid: record.cid,
      chapterId: record.chapterId,
      chapterTitle: chapter.title,
      pageNo: record.pageNo,
    );
  }

  Widget _content(Comic comic) {
    final chapterState = chaptersHandler.state;
    final commentCount =
        _preview?.total ?? comic.totalComments ?? comic.commentsCount;
    final delta = _liked == null || _liked == comic.isLiked
        ? 0
        : _liked!
        ? 1
        : -1;
    return SingleChildScrollView(
      controller: _scrollController,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppTheme.pagePadding,
        6,
        AppTheme.pagePadding,
        28,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            spacing: 22,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ComicHeaderInfo(
                data: comic,
                likes: max(0, comic.totalLikes + delta),
              ),
              ComicActionBar(
                comicId: widget.id,
                data: comic,
                chapters: chapterState.data ?? const [],
                commentCount: commentCount,
                onComments: _comments,
                onLiked: (liked) => setState(() => _liked = liked),
              ),
              DescriptionBox(description: comic.description),
              if (chapterState.shouldLoading)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CupertinoActivityIndicator()),
                )
              else if (chapterState.hasError)
                Center(
                  child: TextButton(
                    onPressed: chaptersHandler.refresh,
                    child: const Text('目录加载失败，点此重试'),
                  ),
                )
              else
                ValueListenableBuilder(
                  valueListenable: _readRecordNotifier,
                  builder: (_, record, _) => ChaptersList(
                    chapters: chapterState.data ?? const [],
                    startRead: _startRead,
                    readRecord: _validRecord(record),
                    onRetry: chaptersHandler.refresh,
                  ),
                ),
              if (comic.allowComment)
                CommentPreview(
                  count: commentCount,
                  preview: _preview,
                  onOpen: _comments,
                  onWrite: () => _comments(write: true),
                  onThread: _thread,
                ),
              DetailsInfo(comic: comic),
              TitleBox(
                title: '相关推荐',
                builder: (_) => Recommendation(id: widget.id),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = handler.state.data?.comic;
    return RouteAwarePageWrapper(
      builder: (context, completed) {
        final ready = completed && data != null;
        return Scaffold(
          appBar: AppBar(
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            centerTitle: true,
            leading: IconButton(
              tooltip: '返回',
              onPressed: () => Navigator.maybePop(context),
              icon: const Icon(CupertinoIcons.back),
            ),
            title: ValueListenableBuilder<bool>(
              valueListenable: _showTitleNotifier,
              builder: (context, visible, _) => AnimatedOpacity(
                opacity: visible ? 1 : 0,
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 180),
                child: Text(
                  data?.title ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            actions: [
              if (ready)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 10),
                  child: Center(
                    child: ValueListenableBuilder(
                      valueListenable: _readRecordNotifier,
                      builder: (_, record, _) => ComicMoreMenu(
                        onCopyTitle: () => _copyTitle(data.title),
                        onChooseFolder: () => _chooseFolder(data),
                        onRestart: _validRecord(record) == null
                            ? null
                            : _restartReading,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          body: SafeArea(
            top: false,
            child: switch (handler.state) {
              Error(:final error) => ErrorPage(
                errorMessage: error.toString(),
                onRetry: handler.refresh,
              ),
              _ when ready => _content(data),
              _ => const _DetailPlaceholder(),
            },
          ),
          bottomNavigationBar:
              ready && chaptersHandler.state is Success && _chapters.isNotEmpty
              ? ValueListenableBuilder(
                  valueListenable: _readRecordNotifier,
                  builder: (_, record, _) => ComicReadButtons(
                    readRecord: _validRecord(record),
                    onStartRead: _startRead,
                  ),
                )
              : null,
        );
      },
    );
  }
}

class _DetailPlaceholder extends StatelessWidget {
  const _DetailPlaceholder();

  @override
  Widget build(BuildContext context) => const SingleChildScrollView(
    padding: EdgeInsets.all(16),
    child: Column(
      spacing: 18,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          spacing: 14,
          children: [
            IosSkeleton(width: 108, height: 156),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 14,
                children: [
                  IosSkeleton(height: 22),
                  IosSkeleton(width: 126, height: 16),
                  IosSkeleton(width: 96, height: 14),
                ],
              ),
            ),
          ],
        ),
        IosSkeleton(height: 64),
        IosSkeleton(height: 16),
        IosSkeleton(height: 16),
      ],
    ),
  );
}
