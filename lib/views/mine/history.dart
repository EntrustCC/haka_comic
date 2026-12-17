import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart' show Icons, Tooltip;
import 'package:flutter/services.dart';
import 'package:flutter_context_menu/flutter_context_menu.dart';
import 'package:cc_comic/mixin/pagination.dart';
import 'package:cc_comic/network/models.dart';
import 'package:cc_comic/database/history_helper.dart';
import 'package:cc_comic/utils/common.dart';
import 'package:cc_comic/utils/log.dart';
import 'package:cc_comic/views/comics/common_pagination_footer.dart';
import 'package:cc_comic/views/comics/common_tmi_list.dart';
import 'package:cc_comic/widgets/error_page.dart';
import 'package:cc_comic/widgets/ios/ios_dialogs.dart';
import 'package:cc_comic/widgets/ios/ios_glass_button.dart';
import 'package:cc_comic/widgets/ios/ios_page_scaffold.dart';
import 'package:cc_comic/widgets/toast.dart';

class History extends StatefulWidget {
  const History({super.key, this.queryPage});

  final Future<HistoryPageResult> Function(int)? queryPage;

  @override
  State<History> createState() => _HistoryState();
}

class _HistoryState extends State<History> with PaginationMixin {
  final _helper = HistoryHelper();
  HistoryPageResult? _data;
  bool _loading = false;
  bool _failed = false;
  bool _clearing = false;
  int _request = 0;

  @override
  bool get pagination => false;

  @override
  void initState() {
    super.initState();
    _helper.addListener(_reload);
    _load(1);
  }

  @override
  void dispose() {
    _helper.removeListener(_reload);
    super.dispose();
  }

  void _reload() {
    if (!mounted) return;
    _load(1);
    if (scrollController.hasClients) scrollController.jumpTo(0);
  }

  Future<void> _load(int page) async {
    final request = ++_request;
    setState(() {
      _loading = true;
      _failed = false;
      if (page == 1) _data = null;
    });
    try {
      final next = await (widget.queryPage ?? _helper.queryPage)(page);
      if (!mounted || request != _request) return;
      final previous = _data;
      setState(() {
        _data = page == 1 || previous == null
            ? next
            : HistoryPageResult(
                comics: [...previous.comics, ...next.comics],
                hasMore: next.hasMore,
                page: next.page,
              );
        _loading = false;
      });
    } catch (error, stack) {
      Log.e('Get history error', error: error, stackTrace: stack);
      if (!mounted || request != _request) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  @override
  Future<void> loadMore() async {
    final data = _data;
    if (_loading || _failed || data == null || !data.hasMore) return;
    await _load(data.page + 1);
  }

  Future<void> _clearHistory() async {
    if (_clearing || _data?.comics.isEmpty != false) return;
    setState(() => _clearing = true);
    try {
      final confirmed = await IosDialogs.confirm(
        context,
        title: '清除最近浏览？',
        message: '仅移除浏览记录，不影响已收藏或下载的漫画。',
        confirmLabel: '清除',
        destructive: true,
      );
      if (confirmed && mounted) await _helper.deleteAll();
    } catch (error, stack) {
      Log.e('Clear history error', error: error, stackTrace: stack);
      if (mounted) Toast.show(message: '清除浏览记录失败');
    } finally {
      if (mounted) setState(() => _clearing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final clear = _clearing || data?.comics.isEmpty != false
        ? null
        : _clearHistory;
    return IosPageScaffold(
      title: '最近浏览',
      trailing: Tooltip(
        message: '清除最近浏览',
        child: Platform.isIOS
            ? IosGlassButton(
                label: '清除最近浏览',
                systemImage: 'trash',
                iconOnly: true,
                onPressed: clear,
              )
            : CupertinoButton(
                onPressed: clear,
                padding: EdgeInsets.zero,
                minimumSize: const Size(44, 44),
                child: const Icon(CupertinoIcons.trash, size: 20),
              ),
      ),
      body: data != null
          ? CommonTMIList(
              heading: '浏览记录',
              summary: '最近打开的漫画在前面',
              emptyTitle: '还没有浏览记录',
              emptyDetail: '打开过的漫画会显示在这里。',
              onItemSelected: _onItemSelected,
              contextMenu: menu,
              controller: scrollController,
              comics: data.comics,
              footerBuilder: (_) => CommonPaginationFooter(
                loading: _loading,
                onLoadMore: data.hasMore ? loadMore : null,
                onRetry: _failed ? () => _load(data.page + 1) : null,
                showEnd: !data.hasMore && data.page > 1,
              ),
            )
          : _failed
          ? ErrorPage(errorMessage: '浏览记录加载失败', onRetry: _reload)
          : const Center(child: CupertinoActivityIndicator()),
    );
  }

  final entries = <ContextMenuEntry>[
    MenuItem(
      label: Text(
        '复制标题',
        style: TextStyle(fontFamily: isLinux ? 'HarmonyOS Sans' : null),
      ),
      icon: const Icon(Icons.copy),
      value: 'copy',
    ),
    MenuItem(
      label: Text(
        '删除记录',
        style: TextStyle(fontFamily: isLinux ? 'HarmonyOS Sans' : null),
      ),
      icon: const Icon(Icons.delete),
      value: 'delete',
    ),
  ];

  late final menu = ContextMenu(entries: entries, padding: const .all(8.0));

  Future<void> _onItemSelected(dynamic key, ComicBase item) async {
    switch (key) {
      case 'copy':
        await Clipboard.setData(ClipboardData(text: item.title));
        if (mounted) Toast.show(message: '已复制');
      case 'delete':
        try {
          await _helper.delete(item.uid);
        } catch (error, stack) {
          Log.e('Delete history entry error', error: error, stackTrace: stack);
          if (mounted) Toast.show(message: '删除浏览记录失败');
        }
    }
  }
}
