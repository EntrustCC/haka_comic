import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/views/settings/blacklist.dart';
import 'package:haka_comic/views/settings/tag_block.dart';
import 'package:haka_comic/views/settings/word_block.dart';
import 'package:haka_comic/widgets/ios/ios_page_scaffold.dart';

class BlockSettings extends StatelessWidget {
  const BlockSettings({super.key});

  @override
  Widget build(BuildContext context) {
    return const DefaultTabController(length: 3, child: _BlockSettingsBody());
  }
}

class _BlockSettingsBody extends StatelessWidget {
  const _BlockSettingsBody();

  @override
  Widget build(BuildContext context) {
    final tabs = DefaultTabController.of(context);
    return IosPageScaffold(
      title: '屏蔽',
      body: AnimatedBuilder(
        animation: tabs,
        builder: (context, _) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: CupertinoSlidingSegmentedControl<int>(
                groupValue: tabs.index,
                onValueChanged: (index) {
                  if (index != null) tabs.animateTo(index);
                },
                children: const {
                  0: Padding(padding: EdgeInsets.all(8), child: Text('分类')),
                  1: Padding(padding: EdgeInsets.all(8), child: Text('标签')),
                  2: Padding(padding: EdgeInsets.all(8), child: Text('关键词')),
                },
              ),
            ),
            const Expanded(
              child: TabBarView(
                children: [Blacklist(), TagBlock(), WordBlock()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
