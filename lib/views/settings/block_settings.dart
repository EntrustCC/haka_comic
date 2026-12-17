import 'dart:async';
import 'dart:io';

import 'package:cc_comic/widgets/ios/ios_settings_page.dart';
import 'package:cc_comic/config/app_config.dart';
import 'package:cc_comic/providers/block_provider.dart';
import 'package:cc_comic/views/settings/blacklist.dart';
import 'package:provider/provider.dart';
import 'package:cc_comic/views/settings/tag_block.dart';
import 'package:cc_comic/views/settings/word_block.dart';
import 'package:cc_comic/widgets/ios/ios_page_scaffold.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoSlidingSegmentedControl;
import 'package:material_ui/material_ui.dart';

String? blockEntryError(String label, String value, List<String> entries) {
  if (value.length < 2 || value.length > 20) return '$label长度应为2~20个字符';
  if (entries.contains(value)) return '「$value」已存在';
  return null;
}

class BlockSettings extends StatefulWidget {
  const BlockSettings({super.key});

  @override
  State<BlockSettings> createState() => _BlockSettingsState();
}

class _BlockSettingsState extends State<BlockSettings>
    with SingleTickerProviderStateMixin {
  late final _tabs = TabController(length: 3, vsync: this);

  @override
  void dispose() {
    if (!Platform.isIOS) _tabs.dispose();
    super.dispose();
  }

  bool _saving = false;

  void _message(String text) {
    if (!mounted || ModalRoute.of(context)?.isCurrent == false) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _change(String id, Object? payload) async {
    if (payload is! String) return;
    if (id == 'category') {
      if (!categories.contains(payload)) return;
      final next = AppConf().blacklist.toSet();
      if (!next.remove(payload)) next.add(payload);
      setState(() => AppConf().blacklist = next.toList());
      return;
    }
    if (_saving ||
        !const {'addTag', 'deleteTag', 'addWord', 'deleteWord'}.contains(id)) {
      return;
    }
    final provider = context.read<BlockProvider>();
    final tag = id.endsWith('Tag');
    final add = id.startsWith('add');
    final entries = tag ? provider.blockedTags : provider.blockedWords;
    final value = add ? payload.trim() : payload;
    if (add) {
      final error = blockEntryError(tag ? '标签' : '关键词', value, entries);
      if (error != null) return _message(error);
    } else if (!entries.contains(value)) {
      return;
    }
    setState(() => _saving = true);
    try {
      final update = tag
          ? (add ? provider.insertTag : provider.deleteTag)
          : (add ? provider.insertWord : provider.deleteWord);
      await update(value);
    } catch (_) {
      _message('保存失败，请重试');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (Platform.isIOS) {
      final blocked = context.watch<BlockProvider>();
      return IosSettingsPage(
        state: {
          'page': 'blocked',
          'title': '内容屏蔽',
          'categories': categories,
          'selected': AppConf().blacklist,
          'tags': blocked.blockedTags,
          'words': blocked.blockedWords,
          'saving': _saving,
        },
        select: (id, value) => unawaited(_change(id, value)),
      );
    }
    return IosPageScaffold(
      title: '内容屏蔽',
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: ListenableBuilder(
                  listenable: _tabs,
                  builder: (context, _) {
                    const labels = ['分类', '标签', '标题关键词'];
                    return CupertinoSlidingSegmentedControl<int>(
                      groupValue: _tabs.index,
                      children: {
                        for (var index = 0; index < labels.length; index++)
                          index: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Text(
                              labels[index],
                              textAlign: TextAlign.center,
                            ),
                          ),
                      },
                      onValueChanged: (index) {
                        if (index != null) _tabs.animateTo(index);
                      },
                    );
                  },
                ),
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: const [Blacklist(), TagBlock(), WordBlock()],
            ),
          ),
        ],
      ),
    );
  }
}
