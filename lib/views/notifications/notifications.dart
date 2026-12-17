import 'dart:async';
import 'dart:io';

import 'package:cc_comic/network/http.dart' show fetchNotifications;
import 'package:cc_comic/network/models.dart';
import 'package:cc_comic/utils/log.dart';
import 'package:cc_comic/widgets/ios/ios_page_scaffold.dart';
import 'package:cc_comic/widgets/ios/ios_settings_page.dart';
import 'package:cc_comic/widgets/ui_avatar.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoActivityIndicator;
import 'package:material_ui/material_ui.dart';

class Notifications extends StatefulWidget {
  const Notifications({
    super.key,
    this.fetch = fetchNotifications,
    this.nativeBuilder,
  });

  final Future<NotificationsResponse> Function(int) fetch;
  @visibleForTesting
  final NativeSettingBuilder? nativeBuilder;

  @override
  State<Notifications> createState() => _NotificationsState();
}

class _NotificationsState extends State<Notifications> {
  List<NotificationDoc> _items = [];
  int _page = 0;
  int _pages = 1;
  bool _loading = true;
  bool _failed = false;
  bool _appendError = false;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_load(1));
  }

  bool get _hasMore => _items.isNotEmpty && _page < _pages;

  Future<void> _load(int page) async {
    final serial = ++_requestId;
    setState(() {
      _loading = true;
      _failed = false;
      _appendError = false;
      _refreshFailed = false;
    });
    try {
      final data = (await widget.fetch(page)).notifications;
      if (!mounted || serial != _requestId) return;
      final byID = {
        if (page > 1)
          for (final item in _items) _id(item): item,
        for (final item in data.docs) _id(item): item,
      };
      // Advance only after the page arrived, so a failed append can be retried.
      setState(() {
        _items = byID.values.toList();
        _page = page;
        _pages = data.pages;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || serial != _requestId) return;
      Log.e('Fetch notifications error', error: error);
      setState(() {
        _loading = false;
        _failed = page == 1 && _items.isEmpty;
        _appendError = !_failed;
        _refreshFailed = page == 1;
      });
    }
  }

  String _id(NotificationDoc item) => item.uid.isEmpty ? item.id : item.uid;

  String _time(NotificationDoc item) {
    final date =
        (DateTime.tryParse(item.updatedAt) ?? DateTime.tryParse(item.createdAt))
            ?.toLocal();
    if (date == null) return '';
    String two(int value) => value.toString().padLeft(2, '0');
    return '${date.year}-${two(date.month)}-${two(date.day)} '
        '${two(date.hour)}:${two(date.minute)}';
  }

  Future<void> _action(String id) async {
    switch (id) {
      case 'refresh':
        await _load(1);
      case 'more' when !_loading && _hasMore:
        await _load(_page + 1);
      case 'retryAppend' when _appendError:
        await _load(_page == 0 || _refreshFailed ? 1 : _page + 1);
    }
  }

  bool _refreshFailed = false;

  @override
  Widget build(BuildContext context) {
    final status = _items.isNotEmpty
        ? 'ready'
        : _loading
        ? 'loading'
        : _failed
        ? 'error'
        : 'empty';
    if (Platform.isIOS || widget.nativeBuilder != null) {
      return IosSettingsPage(
        nativeBuilder: widget.nativeBuilder,
        state: {
          'page': 'notifications',
          'title': '通知',
          'status': status,
          'loading': _loading,
          'hasMore': _hasMore,
          'appendError': _appendError,
          'items': [
            for (final item in _items)
              {
                'id': _id(item),
                'title': item.title.trim(),
                'content': item.content,
                'time': _time(item),
                'system': item.system,
              },
          ],
        },
        select: (id, _) => unawaited(_action(id)),
        onRequest: _action,
      );
    }
    return IosPageScaffold(
      title: '通知',
      body: RefreshIndicator.adaptive(
        onRefresh: () => _action('refresh'),
        child: _items.isEmpty
            ? LayoutBuilder(
                builder: (_, constraints) => ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    SizedBox(
                      height: constraints.maxHeight,
                      child: Center(child: _empty(status)),
                    ),
                  ],
                ),
              )
            : NotificationListener<ScrollUpdateNotification>(
                onNotification: (event) {
                  if (event.metrics.extentAfter < 180 && !_appendError) {
                    unawaited(_action('more'));
                  }
                  return false;
                },
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  itemCount: _items.length + 1,
                  separatorBuilder: (_, _) => const Divider(),
                  itemBuilder: (_, index) {
                    if (index == _items.length) {
                      return Center(
                        child: _loading
                            ? const CupertinoActivityIndicator()
                            : _appendError || _hasMore
                            ? TextButton(
                                onPressed: () => _action(
                                  _appendError ? 'retryAppend' : 'more',
                                ),
                                child: Text(_appendError ? '点按重试' : '加载更多'),
                              )
                            : const Text('已显示全部通知'),
                      );
                    }
                    final item = _items[index];
                    return ListTile(
                      key: ValueKey(_id(item)),
                      leading: UiAvatar(size: 38, source: item.sender.avatar),
                      title: Text(
                        item.title.isEmpty ? item.content : item.title,
                      ),
                      subtitle: Text(
                        [
                          if (item.title.isNotEmpty &&
                              item.content != item.title)
                            item.content,
                          if (_time(item).isNotEmpty) _time(item),
                        ].join('\n'),
                      ),
                    );
                  },
                ),
              ),
      ),
    );
  }

  Widget _empty(String status) {
    if (status == 'loading') return const CupertinoActivityIndicator();
    final error = status == 'error';
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            error ? Icons.wifi_off_rounded : Icons.notifications_none_rounded,
            size: 32,
          ),
          const SizedBox(height: 12),
          Text(
            error ? '无法加载通知' : '暂无通知',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          if (error)
            TextButton(
              onPressed: () => _action('refresh'),
              child: const Text('重试'),
            )
          else
            const Padding(
              padding: EdgeInsets.only(top: 5),
              child: Text('新通知会显示在这里。'),
            ),
        ],
      ),
    );
  }
}
