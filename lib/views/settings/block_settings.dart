import 'package:cc_comic/views/settings/blacklist.dart';
import 'package:cc_comic/views/settings/tag_block.dart';
import 'package:cc_comic/views/settings/word_block.dart';
import 'package:cc_comic/widgets/ios/ios_page_scaffold.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoSlidingSegmentedControl;
import 'package:material_ui/material_ui.dart';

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
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
