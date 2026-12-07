import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart' show Colors, Material;
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:haka_comic/database/history_helper.dart';
import 'package:haka_comic/database/read_record_helper.dart';
import 'package:haka_comic/network/http.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/router/aware_page_wrapper.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/utils/log.dart';
import 'package:haka_comic/utils/request/request.dart';
import 'package:haka_comic/utils/ui.dart';
import 'package:haka_comic/views/comic_details/chapters_list.dart';
import 'package:haka_comic/views/comic_details/comic_actions.dart';
import 'package:haka_comic/views/comic_details/creator.dart';
import 'package:haka_comic/views/comic_details/description_box.dart';
import 'package:haka_comic/views/comic_details/header_info.dart';
import 'package:haka_comic/views/comic_details/local_folders.dart';
import 'package:haka_comic/views/comic_details/read_buttons.dart';
import 'package:haka_comic/views/comic_details/read_status_bar.dart';
import 'package:haka_comic/views/comic_details/recommendation.dart';
import 'package:haka_comic/views/comic_details/tag_group.dart';
import 'package:haka_comic/views/comic_details/title_box.dart';
import 'package:haka_comic/views/reader/state/comic_state.dart';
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

  Future<void> _updateReadRecord() async {
    _readRecordNotifier.value = await _helper.query(widget.id);
  }

  Future<void> _copyTitle(Comic? data) async {
    await Clipboard.setData(ClipboardData(text: data?.title ?? ''));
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
  void _startRead({String? chapterId, int? pageNo}) {
    final data = handler.state.data!.comic;
    // 如果没有章节，直接返回
    if (_chapters.isEmpty) return;

    final chapter = _chapters.firstWhere(
      (element) => element.id == chapterId,
      orElse: () => _chapters.first,
    );
    context.push(
      '/reader',
      extra: ComicState(
        id: widget.id,
        title: data.title,
        chapters: _chapters,
        chapter: chapter,
        pageNo: pageNo ?? 0,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = handler.state.data?.comic;

    return RouteAwarePageWrapper(
      builder: (context, completed) {
        return IosPageScaffold(
          title: data?.title ?? '漫画详情',
          trailing: IosMenuButton(
            tooltip: '更多',
            items: [
              const IosMenuItem(
                id: 'copy-title',
                title: '复制标题',
                systemImage: 'doc.on.doc',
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
                case 'copy-title':
                  _copyTitle(data);
                case 'open-folders':
                  _openFoldersDrawer(data);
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
                  if (!completed) {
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
                      SingleChildScrollView(
                        controller: _scrollController,
                        padding: const EdgeInsets.fromLTRB(
                          AppTheme.pagePadding,
                          4,
                          AppTheme.pagePadding,
                          32,
                        ),
                        child: Column(
                          spacing: 18,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ComicHeaderInfo(data: data.comic),
                            if (data.comic.categories.isNotEmpty ||
                                data.comic.tags.isNotEmpty)
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  if (data.comic.categories.isNotEmpty)
                                    ComicTagGroup(data: data.comic, type: '分类'),
                                  if (data.comic.tags.isNotEmpty)
                                    ComicTagGroup(data: data.comic, type: '标签'),
                                ],
                              ),

                            ValueListenableBuilder(
                              valueListenable: _readRecordNotifier,
                              builder: (context, value, child) =>
                                  ComicActionBar(
                                    comicId: widget.id,
                                    data: data.comic,
                                    readRecord: value,
                                    onStartRead: _startRead,
                                    chapters: chapters,
                                  ),
                            ),

                            if (UiMode.m1(context))
                              ValueListenableBuilder(
                                valueListenable: _readRecordNotifier,
                                builder: (context, value, child) {
                                  return ComicReadButtons(
                                    readRecord: value,
                                    onStartRead: _startRead,
                                  );
                                },
                              ),

                            ValueListenableBuilder(
                              valueListenable: _readRecordNotifier,
                              builder: (context, value, child) {
                                return ReadStatusBar(readRecord: value);
                              },
                            ),

                            ComicCreator(
                              creator: data.comic.creator,
                              updatedAt: data.comic.updated_at,
                            ),
                            const SizedBox(height: 4),
                            ChaptersList(
                              chapters: chapters,
                              startRead: _startRead,
                            ),
                            const SizedBox(height: 4),
                            DescriptionBox(description: data.comic.description),
                            const SizedBox(height: 4),
                            TitleBox(
                              title: '相关推荐',
                              builder: (context) {
                                return Recommendation(id: widget.id);
                              },
                            ),
                          ],
                        ),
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

  void _openFoldersDrawer(Comic? data) {
    if (data == null) return;
    final size = MediaQuery.sizeOf(context);
    Navigator.of(context).push<void>(
      PageRouteBuilder<void>(
        opaque: false,
        barrierDismissible: true,
        barrierColor: Colors.black54,
        pageBuilder: (context, animation, secondaryAnimation) => Align(
          alignment: Alignment.centerRight,
          child: SizedBox(
            width: size.width < 420 ? size.width : 420,
            height: size.height,
            child: Material(
              color: CupertinoColors.systemBackground.resolveFrom(context),
              child: LocalFolders(comic: data),
            ),
          ),
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final position = Tween<Offset>(
            begin: const Offset(1, 0),
            end: Offset.zero,
          ).chain(CurveTween(curve: Curves.easeOutCubic));
          return SlideTransition(
            position: animation.drive(position),
            child: child,
          );
        },
      ),
    );
  }
}
