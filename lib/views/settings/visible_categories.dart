import 'dart:async';
import 'dart:io';

import 'package:cc_comic/widgets/ios/ios_page_scaffold.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoButton;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:cc_comic/config/app_config.dart';
import 'package:cc_comic/views/settings/widgets/category_selection_grid.dart';

/// 所有分类
List<String> categories = [
  "排行榜",
  "留言板",
  "最近更新",
  "随机本子",
  "大家都在看",
  "大濕推薦",
  "那年今天",
  "官方都在看",
  "嗶咔漢化",
  "全彩",
  "長篇",
  "同人",
  "短篇",
  "圓神領域",
  "碧藍幻想",
  "CG雜圖",
  "英語 ENG",
  "生肉",
  "純愛",
  "百合花園",
  "後宮閃光",
  "扶他樂園",
  "耽美花園",
  "偽娘哲學",
  "單行本",
  "姐姐系",
  "妹妹系",
  "性轉換",
  "SM",
  "足の恋",
  "人妻",
  "NTR",
  "強暴",
  "非人類",
  "艦隊收藏",
  "Love Live",
  "SAO 刀劍神域",
  "Fate",
  "東方",
  "WEBTOON",
  "禁書目錄",
  "歐美",
  "Cosplay",
  "重口地帶",
];

typedef VisibleCategoriesNativeBuilder = Widget Function(
  BuildContext context,
  Map<String, Object?> snapshot,
  void Function(String, String?) select,
);

class VisibleCategories extends StatefulWidget {
  const VisibleCategories({super.key, this.nativeBuilder});

  @visibleForTesting
  final VisibleCategoriesNativeBuilder? nativeBuilder;

  @override
  State<VisibleCategories> createState() => _VisibleCategoriesState();
}

class _VisibleCategoriesState extends State<VisibleCategories> {
  final Set<String> _selected = AppConf().visibleCategories.isEmpty
      ? categories.toSet()
      : AppConf().visibleCategories.toSet();

  bool get _all => _selected.containsAll(categories);

  String get _summary {
    if (_all) return '显示全部分类';
    final count = categories.where(_selected.contains).length;
    return count == 0 ? '未选择分类，首页将显示全部分类。' : '已选 $count 项';
  }

  void _storeSelection() {
    AppConf().visibleCategories = _all ? [] : _selected.toList();
  }

  void _selectAll() {
    if (_all) return;
    setState(() => _selected.addAll(categories));
    _storeSelection();
  }

  void _handleNative(String action, String? name) {
    if (!mounted || ModalRoute.of(context)?.isCurrent == false) return;
    switch (action) {
      case 'back':
        unawaited(Navigator.maybePop(context));
      case 'all':
        _selectAll();
      case 'toggle' when name != null:
        _toggleCategory(name, !_selected.contains(name));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (Platform.isIOS || widget.nativeBuilder != null) {
      final model = <String, Object?>{
        'categories': categories,
        'selected': _selected.toList(),
        'all': _all,
        'summary': _summary,
        'dark': Theme.of(context).brightness == Brightness.dark,
        'tint': Theme.of(context).colorScheme.primary.toARGB32(),
      };
      return Scaffold(
        body: SafeArea(
          child:
              widget.nativeBuilder?.call(context, model, _handleNative) ??
              _IosVisibleCategories(snapshot: model, onSelect: _handleNative),
        ),
      );
    }

    return IosPageScaffold(
      title: '编辑分类',
      trailing: CupertinoButton(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        minimumSize: const Size(44, 44),
        onPressed: _all ? null : _selectAll,
        child: const Text('全选', maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      body: CategorySelectionList(
        title: '选择要显示的分类',
        summary: _summary,
        categories: categories,
        selected: _selected,
        onChanged: _toggleCategory,
      ),
    );
  }

  void _toggleCategory(String item, bool selected) {
    if (!categories.contains(item) || _selected.contains(item) == selected) {
      return;
    }
    setState(() {
      if (selected) {
        _selected.add(item);
      } else {
        _selected.remove(item);
      }
    });
    _storeSelection();
  }
}

class _IosVisibleCategories extends StatefulWidget {
  const _IosVisibleCategories({required this.snapshot, required this.onSelect});

  final Map<String, Object?> snapshot;
  final void Function(String, String?) onSelect;

  @override
  State<_IosVisibleCategories> createState() => _IosVisibleCategoriesState();
}

class _IosVisibleCategoriesState extends State<_IosVisibleCategories> {
  MethodChannel? _channel;

  @override
  void didUpdateWidget(covariant _IosVisibleCategories oldWidget) {
    super.didUpdateWidget(oldWidget);
    unawaited(_update());
  }

  Future<void> _update() async {
    final channel = _channel;
    if (!mounted || channel == null) return;
    try {
      await channel.invokeMethod<void>('update', widget.snapshot);
    } on PlatformException catch (error, stack) {
      if (mounted) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stack,
            library: 'cc comic category preferences',
          ),
        );
      }
    }
  }

  void _created(int id) {
    if (!mounted) return;
    final channel = MethodChannel('cc_comic/visible_categories/$id');
    _channel = channel;
    channel.setMethodCallHandler((call) async {
      if (!mounted || call.method != 'selected') return;
      final arguments = call.arguments;
      if (arguments is! Map) return;
      final action = arguments['action'];
      final name = arguments['name'];
      if (action is String) {
        widget.onSelect(action, name is String ? name : null);
      }
    });
    unawaited(_update());
  }

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => UiKitView(
    viewType: 'cc_comic/visible_categories',
    creationParams: widget.snapshot,
    creationParamsCodec: const StandardMessageCodec(),
    onPlatformViewCreated: _created,
  );
}
