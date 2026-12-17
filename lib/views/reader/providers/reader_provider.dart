import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:cc_comic/config/app_config.dart';
import 'package:cc_comic/database/read_record_helper.dart';
import 'package:cc_comic/network/http.dart' hide register;
import 'package:cc_comic/network/models.dart';
import 'package:cc_comic/utils/common.dart';
import 'package:cc_comic/utils/log.dart';
import 'package:cc_comic/utils/request/request.dart';
import 'package:cc_comic/views/download/fetch_local_images.dart';
import 'package:cc_comic/views/reader/state/comic_state.dart';
import 'package:cc_comic/views/reader/state/read_mode.dart';
import 'package:cc_comic/views/reader/utils/image_preload_controller.dart';
import 'package:cc_comic/views/reader/utils/reader_volume_buttons.dart';
import 'package:cc_comic/views/reader/utils/utils.dart';
import 'package:cc_comic/widgets/toast.dart';
import 'package:provider/provider.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:volume_button_override/volume_button_override.dart';

extension BuildContextReader on BuildContext {
  ReaderProvider get reader => read<ReaderProvider>();
  ReaderProvider get watcher => watch<ReaderProvider>();
  T selector<T>(T Function(ReaderProvider) s) => select<ReaderProvider, T>(s);
}

typedef FetchImageHandler =
    RequestHandlerWithParams<List<ImageBase>, FetchChapterImagesPayload>;

typedef FetchImages = Future<List<ImageBase>> Function(
  FetchChapterImagesPayload payload,
);

class ReaderProvider extends RequestProvider {
  ReaderProvider({
    required ComicState state,
    FetchImages? fetchImages,
    Future<void> Function(ComicReadRecord record)? saveReadRecord,
    Duration readRecordDebounceDuration = const Duration(milliseconds: 50),
  }) {
    id = state.id;
    title = state.title;
    chapters = state.chapters;
    chapter = state.chapter;
    pageNo = state.pageNo;
    type = state.type;
    _saveReadRecord = saveReadRecord ?? _helper.insert;
    _readRecordDebounceDuration = readRecordDebounceDuration;

    final Future<List<ImageBase>> Function(FetchChapterImagesPayload) request =
        fetchImages ??
        switch (type) {
          ReaderType.network => fetchChapterImages,
          ReaderType.local => fetchLocalImages,
        };

    handler = request.useRequest(
      defaultParams: FetchChapterImagesPayload(
        id: state.id,
        order: chapter.order,
      ),
      onSuccess: (data, _) {
        if (_disposed) return;
        Log.i('Fetch chapter images success', '共 ${data.length} 张');
        preloadController.replaceItems(data);
        if (data.isEmpty) {
          stopPageTurn();
          return;
        }
        _pageNo = _pageNo.clamp(0, data.length - 1);
        preloadPage(pageNo);
        if (_chapterChanged) {
          _chapterChanged = false;
          _queueReadRecord(_pageNo);
        }
      },
      onError: (e, _) {
        if (!_disposed && isPageTurning) stopPageTurn();
        Log.e('Fetch chapter images error', error: e);
      },
    );

    register(handler);
  }

  /// 读取的是本地图片还是网络图片
  late final ReaderType type;

  /// 获取图片的handler
  late final FetchImageHandler handler;

  /// 漫画id
  late final String id;

  /// 漫画名称
  late final String title;

  /// 漫画所有章节
  late final List<Chapter> chapters;

  /// 是否显示顶部/底部工具栏
  bool showToolbar = false;
  bool _disposed = false;
  bool _chapterChanged = false;
  bool _toolbarChangePending = false;

  /// 是否显示菜单锁定按钮
  bool showMenuLock = false;

  /// 锁定状态下菜单锁定按钮是否展开
  bool menuLockExpanded = false;

  /// 展开锁定状态下的菜单锁定按钮
  void expandMenuLock() {
    if (menuLockExpanded) return;
    menuLockExpanded = true;
    notifyListeners();
  }

  /// 收起锁定状态下的菜单锁定按钮
  void collapseMenuLock() {
    if (!menuLockExpanded) return;
    menuLockExpanded = false;
    notifyListeners();
  }

  /// 隐藏菜单锁定按钮
  void hideMenuLock() {
    if (!showMenuLock && !menuLockExpanded) return;
    showMenuLock = false;
    menuLockExpanded = false;
    notifyListeners();
  }

  /// 隐藏工具栏（仅在显示时生效）
  void hideToolbar() {
    if (!showToolbar) {
      hideMenuLock();
      return;
    }
    openOrCloseToolbar();
  }

  /// 切换工具栏显示状态
  void openOrCloseToolbar() {
    if (_disposed || _toolbarChangePending) return;
    _toolbarChangePending = true;
    Future.microtask(() {
      _toolbarChangePending = false;
      if (_disposed) return;
      final willShowToolbar = !showToolbar;

      showToolbar = willShowToolbar;
      _syncAutoReading();
      showMenuLock = willShowToolbar;
      if (!willShowToolbar) {
        menuLockExpanded = false;
      }
      SystemChrome.setEnabledSystemUIMode(
        showToolbar ? SystemUiMode.edgeToEdge : SystemUiMode.immersive,
      );
      notifyListeners();
    });
  }

  /// 阅读模式
  ReadMode _readMode = AppConf().readMode;
  ReadMode get readMode => _readMode;
  set readMode(ReadMode mode) {
    _readMode = mode;
    AppConf().readMode = mode;
    notifyListeners();
  }

  /// 滚动控制器 - 用于精确控制列表滚动位置
  final scrollOffsetController = ScrollOffsetController();
  final itemScrollController = ItemScrollController();
  final pageController = PageController();

  /// 章节图片
  List<ImageBase> get images => handler.state.data ?? [];

  ///多页模式下章节图片
  List<ImageBase>? _multiPageImagesSource;
  List<List<ImageBase>>? _multiPageImagesCache;
  List<List<ImageBase>> get multiPageImages {
    final source = images;
    final cache = _multiPageImagesCache;
    if (cache != null && identical(source, _multiPageImagesSource)) {
      return cache;
    }

    final next = splitList(source, 2);
    _multiPageImagesSource = source;
    _multiPageImagesCache = next;
    return next;
  }

  /// 章节总页数
  int get pageCount =>
      readMode.isDoublePage ? multiPageImages.length : images.length;

  /// 工具栏、沉浸模式和旁白都使用图片页码，双页模式显示当前跨页范围。
  String pageRange(int index) {
    final start = readMode.isDoublePage
        ? toCorrectSinglePageNo(index, 2) + 1
        : index + 1;
    return readMode.isDoublePage && start < images.length
        ? '$start–${start + 1}'
        : '$start';
  }

  /// 漫画当前阅读章节
  late Chapter _chapter;
  Chapter get chapter => _chapter;
  set chapter(Chapter chapter) {
    _chapter = chapter;
    notifyListeners();
  }

  /// 当前章节的索引
  int get chapterIndex =>
      chapters.indexWhere((chapter) => chapter.uid == _chapter.uid);

  /// 是否为第一章
  bool get isFirstChapter => chapter.uid == chapters.first.uid;

  /// 是否为最后一章
  bool get isLastChapter => chapter.uid == chapters.last.uid;

  /// 跳转到指定章节
  void go(Chapter chapter) {
    if (handler.state.loading || this.chapter.uid == chapter.uid) return;
    _flushReadRecord();
    _chapterChanged = true;
    _chapter = chapter;
    _pageNo = 0;
    handler.run(FetchChapterImagesPayload(id: id, order: chapter.order));
  }

  /// 下一章
  void goNext() {
    if (isLastChapter) return;
    final nextChapter = chapters[chapterIndex + 1];
    go(nextChapter);
  }

  /// 上一章
  void goPrevious() {
    if (isFirstChapter) return;
    final previousChapter = chapters[chapterIndex - 1];
    go(previousChapter);
  }

  /// 当前章节第几张图片
  int _pageNo = 0;
  int get pageNo =>
      readMode.isDoublePage ? toCorrectMultiPageNo(_pageNo, 2) : _pageNo;
  set pageNo(int index) {
    _pageNo = index;
    notifyListeners();
  }

  /// 阅读记录数据库助手
  final _helper = ReadRecordHelper();

  Timer? _pageNoTimer;
  ComicReadRecord? _pendingReadRecord;
  late final Future<void> Function(ComicReadRecord record) _saveReadRecord;
  late final Duration _readRecordDebounceDuration;

  // 永远按原始图片序号存档，双页模式仅在界面上使用分组序号。
  void onPageNoChanged(int index) {
    if (_disposed || index == _pageNo) return;
    pageNo = index;
    _queueReadRecord(index);
  }

  void _queueReadRecord(int index) {
    _pageNoTimer?.cancel();
    _pendingReadRecord = ComicReadRecord(
      cid: id,
      chapterId: chapter.id,
      pageNo: index,
      chapterTitle: chapter.title,
    );
    if (_appActive) {
      _pageNoTimer = Timer(_readRecordDebounceDuration, _flushReadRecord);
    } else {
      _flushReadRecord();
    }
  }

  void _flushReadRecord() {
    _pageNoTimer?.cancel();
    final record = _pendingReadRecord;
    _pendingReadRecord = null;
    if (record != null) {
      unawaited(
        _saveReadRecord(record).catchError((Object error) {
          Log.e('Save read record failed', error: error);
        }),
      );
    }
  }

  void onSliderChanged(int index) {
    if (index < 0 || index >= pageCount || index == pageNo) return;
    if (readMode.isVertical) {
      if (!itemScrollController.isAttached) return;
      itemScrollController.jumpTo(index: index);
    } else {
      if (!pageController.hasClients) return;
      pageController.jumpToPage(index);
    }
    onPageNoChanged(
      readMode.isDoublePage ? toCorrectSinglePageNo(index, 2) : index,
    );
  }

  /// VerticalList 跳转 offset
  void pageTurnForVertical(double offset) {
    if (!itemScrollController.isAttached ||
        handler.state.loading ||
        images.isEmpty) {
      return;
    }

    // 一张长图可能跨越多屏。只有实际滚到边缘后再次翻页，才切换章节。
    final position = scrollOffsetController.position;
    if (!position.hasContentDimensions) return;
    if (position.extentBefore <= .5 && offset < 0) {
      if (!isFirstChapter) {
        goPrevious();
      } else {
        Toast.show(message: '没有上一章了');
      }
      return;
    }

    if (position.extentAfter <= .5 && offset > 0) {
      if (!isLastChapter) {
        goNext();
      } else {
        stopPageTurn();
        Toast.show(message: '没有下一章了');
      }
      return;
    }

    final delta = offset.clamp(-position.extentBefore, position.extentAfter);
    if (AppConf().enablePageAnimation) {
      scrollOffsetController.animateScroll(
        offset: delta,
        duration: const Duration(milliseconds: 200),
      );
    } else {
      scrollOffsetController.scrollTo(delta);
    }
  }

  /// HorizontalList 翻页
  void pageTurnForHorizontal([bool isTurnNext = true]) {
    if (!pageController.hasClients || handler.state.loading || pageCount == 0) {
      return;
    }
    void previousPage() {
      if (pageNo == 0) {
        if (!isFirstChapter) {
          goPrevious();
        } else {
          Toast.show(message: '没有上一章了');
        }
        return;
      }

      if (AppConf().enablePageAnimation) {
        pageController.previousPage(
          duration: const Duration(milliseconds: 200),
          curve: Curves.linear,
        );
      } else {
        pageController.jumpToPage(pageController.page!.round() - 1);
      }
    }

    void nextPage() {
      if (pageNo == pageCount - 1) {
        if (!isLastChapter) {
          goNext();
        } else {
          stopPageTurn();
          Toast.show(message: '没有下一章了');
        }
        return;
      }

      if (AppConf().enablePageAnimation) {
        pageController.nextPage(
          duration: const Duration(milliseconds: 200),
          curve: Curves.linear,
        );
      } else {
        pageController.jumpToPage(pageController.page!.round() + 1);
      }
    }

    isTurnNext ? nextPage() : previousPage();
  }

  /// 向前翻页
  void prev() {
    if (readMode.isVertical) {
      pageTurnForVertical(screenHeight * AppConf().slipFactor * -1);
    } else {
      pageTurnForHorizontal(false);
    }
  }

  /// 向后翻页
  void next() {
    if (readMode.isVertical) {
      pageTurnForVertical(screenHeight * AppConf().slipFactor);
    } else {
      pageTurnForHorizontal();
    }
  }

  /// 自动翻页
  bool _isPageTurning = false;
  bool _isSmoothScroll = false;
  bool get isSmoothScroll => _isSmoothScroll;
  bool _appActive = true;
  bool get isPageTurning => _isPageTurning;

  void setAppActive(bool active) {
    if (_disposed || _appActive == active) return;
    _appActive = active;
    if (!active) _flushReadRecord();
    preloadController.setActive(active);
    _syncAutoReading();
  }

  // 前台状态和工具栏独立控制暂停，返回应用时不能覆盖用户的暂停操作。
  void _syncAutoReading() {
    if (!_isPageTurning) return;
    if (!_appActive || showToolbar) {
      turnPageTimer?.cancel();
      turnPageTimer = null;
      _smoothTicker?.stop();
    } else if (_isSmoothScroll) {
      if (_smoothTicker?.isActive == false) _smoothTicker!.start();
    } else {
      _startPageTurnTimer();
    }
  }

  /// 定时翻页定时器
  Timer? turnPageTimer;

  /// 定时翻页间隔
  int _interval = AppConf().interval;
  int get interval => _interval;
  set interval(int interval) {
    _interval = interval;
    AppConf().interval = interval;
    notifyListeners();
  }

  void _startPageTurnTimer() {
    turnPageTimer?.cancel();
    turnPageTimer = Timer.periodic(Duration(seconds: _interval), (timer) {
      if (handler.state case Loading()) return;
      next();
    });
  }

  /// 开始定时翻页
  void startPageTurn() {
    stopPageTurn(notify: false);
    _isPageTurning = true;
    _syncAutoReading();
    notifyListeners();
  }

  /// 平滑滚动 Ticker
  Ticker? _smoothTicker;
  double _scrollSpeed = AppConf().scrollSpeed;
  double get scrollSpeed => _scrollSpeed;
  set scrollSpeed(double value) {
    _scrollSpeed = value;
    AppConf().scrollSpeed = value;
    notifyListeners();
  }

  void updateScrollSpeed(double speed) {
    scrollSpeed = speed;
  }

  /// 开始平滑滚动
  void startSmoothScroll(TickerProvider vsync) {
    stopPageTurn(notify: false);
    _isSmoothScroll = true;
    var previous = Duration.zero;
    Duration? reachedEnd;
    _smoothTicker = vsync.createTicker((elapsed) {
      // 按经过时间换算，避免高刷新率屏幕滚动过快，暂停恢复后也不补滚。
      final micros = (elapsed - previous).inMicroseconds.clamp(0, 50000);
      previous = elapsed;
      if (micros == 0 ||
          handler.state.loading ||
          !itemScrollController.isAttached) {
        reachedEnd = null;
        return;
      }
      final position = scrollOffsetController.position;
      if (!position.hasContentDimensions) return;
      if (position.extentAfter <= .5) {
        // 单屏短章也要留出阅读时间，避免连续跳章。
        reachedEnd ??= elapsed;
        final wait = position.maxScrollExtent <= position.minScrollExtent
            ? Duration(seconds: interval)
            : const Duration(seconds: 1);
        if (elapsed - reachedEnd! >= wait) {
          reachedEnd = null;
          pageTurnForVertical(1);
        }
        return;
      }
      reachedEnd = null;
      final distance =
          _scrollSpeed * 60 * micros / Duration.microsecondsPerSecond;
      scrollOffsetController.scrollTo(
        distance.clamp(0.0, position.extentAfter),
      );
    });
    _isPageTurning = true;
    _syncAutoReading();
    notifyListeners();
  }

  /// 关闭自动翻页（定时 & 平滑 通用）
  void stopPageTurn({bool notify = true}) {
    turnPageTimer?.cancel();
    turnPageTimer = null;
    _smoothTicker?.stop();
    _smoothTicker?.dispose();
    _smoothTicker = null;
    _isSmoothScroll = false;
    _isPageTurning = false;
    if (notify) notifyListeners();
  }

  /// 更新定时翻页间隔
  void updateInterval(int interval) {
    this.interval = interval;
  }

  late ImagePreloadController<ImageBase> preloadController;

  /// 初始化图片预加载控制器
  void initPreloadController(BuildContext context) {
    preloadController = ImagePreloadController<ImageBase>(
      items: images,
      urlResolver: (image) => image.url,
      cacheKeyResolver: (image) => image.cacheKey,
      context: context,
      type: type,
      maxPreloadCount: AppConf().preloadImageCount,
    );
  }

  // 双页阅读时跳过整组可见页，避免下一张预加载又命中当前跨页。
  void preloadPage(int index) {
    final start = readMode.isDoublePage
        ? toCorrectSinglePageNo(index, 2)
        : index;
    preloadController.onAnchorChanged([
      start,
      if (readMode.isDoublePage && start + 1 < images.length) start + 1,
    ]);
  }

  /// 更新预加载解码宽度（与显示端保持一致，保证 ImageCache 命中）
  void updatePreloadCacheWidth(int? cacheWidth) {
    if (preloadController.cacheWidth == cacheWidth) return;
    preloadController.cacheWidth = cacheWidth;
    // cacheWidth 变化会改变 ImageCache key，
    // 旧的已预加载记录必须失效，否则后续锚点落在这些 index 上时不会重新预解码
    preloadController.invalidatePreloaded();
  }

  final volumeController = ReaderVolumeButtons();

  /// 音量+事件
  late final volumeUpAction = ButtonAction(
    id: ButtonActionId.volumeUp,
    onAction: prev,
  );

  /// 音量-事件
  late final volumeDownAction = ButtonAction(
    id: ButtonActionId.volumeDown,
    onAction: next,
  );

  @override
  void dispose() {
    _disposed = true;
    _flushReadRecord();
    pageController.dispose();
    stopPageTurn(notify: false);
    preloadController.dispose();
    volumeController.stopListening();
    super.dispose();
  }
}
