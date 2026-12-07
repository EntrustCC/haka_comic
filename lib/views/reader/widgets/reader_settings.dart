import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:haka_comic/config/app_config.dart';
import 'package:haka_comic/views/reader/providers/list_state_provider.dart';
import 'package:haka_comic/views/reader/providers/reader_provider.dart';
import 'package:haka_comic/widgets/ios/ios_page_scaffold.dart';

class ReaderSettings extends StatefulWidget {
  const ReaderSettings({super.key, this.scrollController});
  final ScrollController? scrollController;

  @override
  State<ReaderSettings> createState() => _ReaderSettingsState();
}

class _ReaderSettingsState extends State<ReaderSettings> {
  final slipFactor = ValueNotifier(AppConf().slipFactor);
  final enableGesture = ValueNotifier(AppConf().enableGesture);
  final enablePageAnimation = ValueNotifier(AppConf().enablePageAnimation);
  final enableVolume = ValueNotifier(AppConf().enableVolume);
  final verticalCenterFraction = ValueNotifier(
    AppConf().verticalCenterFraction,
  );
  final horizontalCenterFraction = ValueNotifier(
    AppConf().horizontalCenterFraction,
  );
  final preloadImageCount = ValueNotifier(AppConf().preloadImageCount);

  @override
  void dispose() {
    slipFactor.dispose();
    enableGesture.dispose();
    enablePageAnimation.dispose();
    enableVolume.dispose();
    verticalCenterFraction.dispose();
    horizontalCenterFraction.dispose();
    preloadImageCount.dispose();
    super.dispose();
  }

  Widget _toggle(
    String title,
    bool value,
    ValueChanged<bool> onChanged, {
    String? subtitle,
  }) {
    return CupertinoListTile(
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle),
      trailing: CupertinoSwitch(value: value, onChanged: onChanged),
    );
  }

  Widget _slider({
    required String title,
    required String description,
    required String label,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required ValueChanged<double> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(title, style: const TextStyle(fontSize: 17)),
              ),
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  color: CupertinoColors.secondaryLabel.resolveFrom(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            description,
            style: TextStyle(
              fontSize: 13,
              height: 1.4,
              color: CupertinoColors.secondaryLabel.resolveFrom(context),
            ),
          ),
          SizedBox(
            height: 40,
            width: double.infinity,
            child: CupertinoSlider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              divisions: divisions,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(String title, List<Widget> children) =>
      CupertinoListSection.insetGrouped(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        header: Text(title),
        hasLeading: false,
        children: children,
      );

  @override
  Widget build(BuildContext context) {
    final showPageNumbers = context.stateSelector((p) => p.showPageNumbers);
    final dimPages = context.stateSelector((p) => p.dimPagesInDarkMode);
    final width = context.stateSelector((p) => p.verticalListWidthRatio);

    return IosPageScaffold(
      title: '阅读设置',
      automaticallyImplyLeading: false,
      trailing: CupertinoButton(
        padding: EdgeInsets.zero,
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('完成'),
      ),
      body: ListView(
        controller: widget.scrollController,
        padding: const EdgeInsets.only(top: 16, bottom: 8),
        children: [
          _section('显示', [
            _toggle(
              '显示页码',
              showPageNumbers,
              (_) => context.stateReader.toggleShowPageNumbers(),
            ),
            _toggle(
              '深色模式下调暗漫画',
              dimPages,
              (v) => context.stateReader.dimPagesInDarkMode = v,
            ),
            _slider(
              title: '漫画宽度',
              label: '${(width * 100).round()}% 屏宽',
              description: '调整连续阅读时漫画的宽度，适合长条漫画和大屏阅读。',
              value: width,
              min: 0.2,
              max: 1,
              divisions: 8,
              onChanged: (v) => context.stateReader.verticalListWidthRatio = v,
            ),
          ]),
          _section('翻页', [
            ValueListenableBuilder(
              valueListenable: slipFactor,
              builder: (context, value, _) => _slider(
                title: '滑动距离',
                label: '${(value * 100).round()}% 屏高',
                description: '连续阅读时，每次翻页移动的距离。',
                value: value,
                min: 0.3,
                max: 1,
                divisions: 7,
                onChanged: (v) {
                  slipFactor.value = v;
                  AppConf().slipFactor = v;
                },
              ),
            ),
            ValueListenableBuilder(
              valueListenable: enablePageAnimation,
              builder: (context, value, _) => _toggle('翻页动画', value, (v) {
                enablePageAnimation.value = v;
                AppConf().enablePageAnimation = v;
              }),
            ),
            ValueListenableBuilder(
              valueListenable: enableVolume,
              builder: (context, value, _) => _toggle('音量键翻页', value, (v) {
                enableVolume.value = v;
                AppConf().enableVolume = v;
                final reader = context.reader;
                if (v) {
                  reader.volumeController.startListening(
                    volumeUpAction: reader.volumeUpAction,
                    volumeDownAction: reader.volumeDownAction,
                  );
                } else {
                  reader.volumeController.stopListening();
                }
              }),
            ),
          ]),
          _section('触控区域', [
            ValueListenableBuilder(
              valueListenable: enableGesture,
              builder: (context, value, _) => _toggle('点击翻页', value, (v) {
                enableGesture.value = v;
                AppConf().enableGesture = v;
              }),
            ),
            ValueListenableBuilder(
              valueListenable: verticalCenterFraction,
              builder: (context, value, _) => _slider(
                title: '条漫菜单区域',
                label: '${(value * 100).round()}% 屏高',
                description: '屏幕中间区域用于呼出菜单，两侧用于翻页。开启点击翻页后生效。',
                value: value,
                min: 0.1,
                max: 0.8,
                divisions: 7,
                onChanged: (v) {
                  verticalCenterFraction.value = v;
                  AppConf().verticalCenterFraction = v;
                },
              ),
            ),
            ValueListenableBuilder(
              valueListenable: horizontalCenterFraction,
              builder: (context, value, _) => _slider(
                title: '页漫菜单区域',
                label: '${(value * 100).round()}% 屏宽',
                description: '横向阅读时，屏幕中间用于呼出菜单的区域。',
                value: value,
                min: 0.1,
                max: 0.8,
                divisions: 7,
                onChanged: (v) {
                  horizontalCenterFraction.value = v;
                  AppConf().horizontalCenterFraction = v;
                },
              ),
            ),
          ]),
          _section('性能', [
            ValueListenableBuilder(
              valueListenable: preloadImageCount,
              builder: (context, value, _) => _slider(
                title: '预加载图片',
                label: '$value 张',
                description: '网络较慢时可以适当增加，数量越多占用的内存也越多。',
                value: value.toDouble(),
                min: 2,
                max: 8,
                divisions: 6,
                onChanged: (v) {
                  final count = v.round();
                  preloadImageCount.value = count;
                  AppConf().preloadImageCount = count;
                  context.reader.preloadController.maxPreloadCount = count;
                },
              ),
            ),
          ]),
        ],
      ),
    );
  }
}
