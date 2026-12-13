import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:haka_comic/database/history_helper.dart';
import 'package:haka_comic/database/read_record_helper.dart';
import 'package:haka_comic/network/http.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/router/aware_page_wrapper.dart';
import 'package:haka_comic/utils/log.dart';
import 'package:haka_comic/utils/request/request.dart';
import 'package:haka_comic/views/comic_details/details_content.dart';
import 'package:haka_comic/views/comic_details/details_chapters_sheet.dart';
import 'package:haka_comic/views/comic_details/local_folders.dart';
import 'package:haka_comic/views/reader/state/comic_state.dart';
import 'package:haka_comic/views/download/background_downloader.dart';
import 'package:haka_comic/widgets/error_page.dart';
import 'package:haka_comic/widgets/ios/ios_menu_button.dart';
import 'package:haka_comic/widgets/ios/ios_page_scaffold.dart';
import 'package:haka_comic/widgets/toast.dart';

class ComicDetails extends StatefulWidget {
  const ComicDetails({super.key, required this.id});

  final String id;

  @override
  State<ComicDetails> createState() => _ComicDetailsState();
}

class _ComicDetailsState extends State<ComicDetails> with RequestMixin {
  final _hisHelper = HistoryHelper();

  /// 漫画详情
  late final handler = fetchComicDetails.useRequest(
    defaultParams: widget.id,
    onSuccess: (data, _) {
      Log.i('Fetch comic details', data);
      _hisHelper.insert(data.comic);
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

  final _scrollController = ScrollController();
  final _helper = ReadRecordHelper();

  // 阅读记录
  final ValueNotifier<ComicReadRecord?> _readRecordNotifier = ValueNotifier(
    null,
  );

  List<Chapter> _chapters = [];
  bool _readRecordLoaded = false;
  int _readRecordRequest = 0;
  bool _openingReader = false;
  bool _showingChapters = false;
  bool _showingFolders = false;
  bool _latestChaptersFirst = true;

  Future<void> _updateReadRecord() async {
    final request = ++_readRecordRequest;
    ComicReadRecord? record;
    try {
      record = await _helper.query(widget.id);
    } catch (error) {
      Log.e('Query read record failed', error: error);
    }
    if (!mounted || request != _readRecordRequest) return;
    _readRecordNotifier.value = record;
    // 首次内容展示前完成本地记录查询，避免用户滚动后再插入进度行。
    if (!_readRecordLoaded) setState(() => _readRecordLoaded = true);
  }

  Future<void> _copyText(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    Toast.show(message: '已复制');
  }

  @override
  void initState() {
    super.initState();

    _updateReadRecord();

    _helper.addListener(_updateReadRecord);
  }

  @override
  void dispose() {
    _scrollController.dispose();

    _helper.removeListener(_updateReadRecord);
    _readRecordNotifier.dispose();

    super.dispose();
  }

  /// 进入阅读
  Future<void> _startRead({String? chapterId, int? pageNo}) async {
    final data = handler.state.data?.comic;
    if (data == null || _chapters.isEmpty || _openingReader) return;
    final index = _chapters.indexWhere((chapter) => chapter.id == chapterId);
    final chapter = index < 0 ? _chapters.first : _chapters[index];
    // 旧记录的章节被移除时回到首章，不把旧页码带入其他章节。
    final requestedPage = pageNo ?? 0;
    final targetPage = index < 0 || requestedPage < 0 ? 0 : requestedPage;
    _openingReader = true;
    try {
      await context.push(
        '/reader',
        extra: ComicState(
          id: widget.id,
          title: data.title,
          chapters: _chapters,
          chapter: chapter,
          pageNo: targetPage,
        ),
      );
    } finally {
      _openingReader = false;
    }
  }

  Future<void> _showChapters(
    List<Chapter> chapters,
    ComicReadRecord? record,
  ) async {
    if (_showingChapters || chapters.isEmpty) return;
    _showingChapters = true;
    Chapter? selected;
    try {
      selected = await showDetailsChaptersSheet(
        context,
        chapters: chapters,
        readRecord: record,
        latestFirst: _latestChaptersFirst,
        onSortChanged: (latest) {
          if (mounted) setState(() => _latestChaptersFirst = latest);
        },
      );
    } finally {
      _showingChapters = false;
    }
    if (!mounted || selected == null) return;
    _startRead(
      chapterId: selected.id,
      pageNo: selected.id == record?.chapterId ? record!.pageNo : 0,
    );
  }

  void _openDownload(Comic data) {
    final chapters = chaptersHandler.state.data;
    if (chapters == null || chapters.isEmpty) return;
    context.push(
      '/downloader',
      extra: {
        'chapters': chapters,
        'downloadComic': DownloadComic(
          id: widget.id,
          title: data.title,
          cover: data.thumb.url,
          image: data.thumb,
        ),
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = handler.state.data?.comic;

    return RouteAwarePageWrapper(
      builder: (context, completed) {
        return IosPageScaffold(
          title: '漫画详情',
          safeAreaBottom: false,
          trailing: IosMenuButton(
            tooltip: '更多',
            items: [
              IosMenuItem(
                id: 'restart',
                title: '从头开始阅读',
                systemImage: 'backward.end',
                enabled:
                    data != null &&
                    chaptersHandler.state.data?.isNotEmpty == true,
              ),
              IosMenuItem(
                id: 'download',
                title: '下载漫画',
                systemImage: 'arrow.down.circle',
                enabled:
                    data != null &&
                    chaptersHandler.state.data?.isNotEmpty == true,
              ),
              IosMenuItem(
                id: 'copy-title',
                title: '复制标题',
                systemImage: 'doc.on.doc',
                enabled: data != null,
              ),
              if (data?.author?.isNotEmpty == true)
                const IosMenuItem(
                  id: 'copy-author',
                  title: '复制作者',
                  systemImage: 'person',
                ),
              if (data?.chineseTeam.isNotEmpty == true)
                const IosMenuItem(
                  id: 'copy-team',
                  title: '复制汉化组',
                  systemImage: 'person.2',
                ),
              if (data != null)
                const IosMenuItem(
                  id: 'open-folders',
                  title: '放入收藏夹',
                  systemImage: 'folder.badge.plus',
                ),
            ],
            onSelected: (id) {
              switch (id) {
                case 'restart':
                  _startRead();
                case 'download':
                  if (data != null) _openDownload(data);
                case 'copy-title':
                  if (data != null) _copyText(data.title);
                case 'copy-author':
                  if (data?.author != null) _copyText(data!.author!);
                case 'copy-team':
                  if (data != null) _copyText(data.chineseTeam);
                case 'open-folders':
                  _openFoldersSheet(data);
                default:
                  break;
              }
            },
          ),
          body: Stack(
            fit: StackFit.expand,
            children: [
              Builder(
                builder: (context) {
                  if (!completed || !_readRecordLoaded) {
                    return const Center(child: CupertinoActivityIndicator());
                  }

                  if (handler.state case Error(:final error)) {
                    return ErrorPage(
                      errorMessage: error.toString(),
                      onRetry: () {
                        handler.refresh();
                        chaptersHandler.refresh();
                      },
                    );
                  }

                  if (chaptersHandler.state case Error(:final error)) {
                    return ErrorPage(
                      errorMessage: error.toString(),
                      onRetry: () {
                        handler.refresh();
                        chaptersHandler.refresh();
                      },
                    );
                  }

                  return switch ((handler.state, chaptersHandler.state)) {
                    (Success(:final data), Success(data: final chapters)) =>
                      ValueListenableBuilder(
                        valueListenable: _readRecordNotifier,
                        builder: (context, record, child) {
                          final current =
                              chapters.any(
                                (chapter) => chapter.id == record?.chapterId,
                              )
                              ? record
                              : null;
                          return DetailsContent(
                            comic: data.comic,
                            chapters: chapters,
                            controller: _scrollController,
                            readRecord: current,
                            onStartRead: _startRead,
                            onShowChapters: () =>
                                _showChapters(chapters, current),
                            latestChaptersFirst: _latestChaptersFirst,
                          );
                        },
                      ),
                    _ => const Center(child: CupertinoActivityIndicator()),
                  };
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openFoldersSheet(Comic? data) async {
    if (data == null || _showingFolders) return;
    _showingFolders = true;
    try {
      await showCupertinoSheet<void>(
        context: context,
        showDragHandle: true,
        scrollableBuilder: (context, controller) =>
            LocalFolders(comic: data, scrollController: controller),
      );
    } finally {
      _showingFolders = false;
    }
  }
}
