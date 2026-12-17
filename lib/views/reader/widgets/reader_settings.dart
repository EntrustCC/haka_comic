import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:cc_comic/config/app_config.dart';
import 'package:cc_comic/views/reader/providers/list_state_provider.dart';
import 'package:cc_comic/views/reader/providers/reader_provider.dart';
import 'package:cc_comic/widgets/ios/ios_slider_setting.dart';

enum _Setting {
  pageNumbers,
  dimInDarkMode,
  comicWidth,
  scrollDistance,
  pageAnimation,
  volumePaging,
  tapPaging,
  verticalMenuArea,
  horizontalMenuArea,
  preloadCount,
}

class _SliderSpec {
  const _SliderSpec(
    this.min,
    this.max,
    this.steps,
    this.unit,
    this.description,
  );

  final double min;
  final double max;
  final int steps;
  final String unit;
  final String description;

  double? normalize(Object? raw) {
    if (raw is! num || !raw.isFinite) return null;
    final step = ((raw.clamp(min, max) - min) / (max - min) * steps).round();
    return min + (max - min) * step / steps;
  }

  String label(double value, {bool endpoint = false}) => unit == '张'
      ? '${value.round()} 张'
      : '${(value * 100).round()}%${endpoint ? '' : ' $unit'}';
}

class _Field {
  const _Field(this.id, this.title, [this.slider]);
  final _Setting id;
  final String title;
  final _SliderSpec? slider;
}

const _groups = <(String, List<_Field>)>[
  (
    '显示',
    [
      _Field(_Setting.pageNumbers, '显示页码'),
      _Field(_Setting.dimInDarkMode, '深色模式下调暗漫画'),
      _Field(
        _Setting.comicWidth,
        '漫画宽度',
        _SliderSpec(.2, 1, 8, '屏宽', '调整连续阅读时漫画的宽度，适合长条漫画和大屏阅读。'),
      ),
    ],
  ),
  (
    '翻页',
    [
      _Field(
        _Setting.scrollDistance,
        '滑动距离',
        _SliderSpec(.3, 1, 7, '屏高', '连续阅读时，每次翻页移动的距离。'),
      ),
      _Field(_Setting.pageAnimation, '翻页动画'),
      _Field(_Setting.volumePaging, '音量键翻页'),
    ],
  ),
  (
    '触控区域',
    [
      _Field(_Setting.tapPaging, '点击翻页'),
      _Field(
        _Setting.verticalMenuArea,
        '条漫菜单区域',
        _SliderSpec(.1, .8, 7, '屏高', '屏幕中间区域用于呼出菜单，两侧用于翻页。开启点击翻页后生效。'),
      ),
      _Field(
        _Setting.horizontalMenuArea,
        '页漫菜单区域',
        _SliderSpec(.1, .8, 7, '屏宽', '横向阅读时，屏幕中间用于呼出菜单的区域。'),
      ),
    ],
  ),
  (
    '性能',
    [
      _Field(
        _Setting.preloadCount,
        '预加载图片',
        _SliderSpec(2, 8, 6, '张', '网络较慢时可以适当增加，数量越多占用的内存也越多。'),
      ),
    ],
  ),
];

final _fields = {
  for (final (_, fields) in _groups)
    for (final field in fields) field.id.name: field,
};

/// Flutter and UIKit share a single definition of the settings and their ranges.
class ReaderSettingsModel {
  ReaderSettingsModel(this.reader, this.list);

  final ReaderProvider reader;
  final ListStateProvider list;

  Object _current(_Setting setting) {
    final prefs = AppConf();
    return switch (setting) {
      _Setting.pageNumbers => list.showPageNumbers,
      _Setting.dimInDarkMode => list.dimPagesInDarkMode,
      _Setting.comicWidth => list.verticalListWidthRatio,
      _Setting.scrollDistance => prefs.slipFactor,
      _Setting.pageAnimation => prefs.enablePageAnimation,
      _Setting.volumePaging => prefs.enableVolume,
      _Setting.tapPaging => prefs.enableGesture,
      _Setting.verticalMenuArea => prefs.verticalCenterFraction,
      _Setting.horizontalMenuArea => prefs.horizontalCenterFraction,
      _Setting.preloadCount => prefs.preloadImageCount,
    };
  }

  Object _value(_Field field) {
    final raw = _current(field.id);
    final slider = field.slider;
    return slider == null ? raw : slider.normalize(raw) ?? slider.min;
  }

  List<Map<String, Object?>> snapshot() => [
    for (final (title, fields) in _groups)
      {
        'title': title,
        'rows': [
          for (final field in fields)
            {
              'id': field.id.name,
              'title': field.title,
              'value': _value(field),
              if (field.slider case final slider?) ...{
                'min': slider.min,
                'max': slider.max,
                'steps': slider.steps,
                'unit': slider.unit,
                'description': slider.description,
                'minimumLabel': slider.label(slider.min, endpoint: true),
                'maximumLabel': slider.label(slider.max, endpoint: true),
              },
            },
        ],
      },
  ];

  void change(String id, Object? raw) {
    final field = _fields[id];
    if (field == null) return;
    final slider = field.slider;
    final value = slider == null
        ? (raw is bool ? raw : null)
        : slider.normalize(raw);
    if (value == null || value == _current(field.id)) return;
    final prefs = AppConf();
    switch (field.id) {
      case _Setting.pageNumbers:
        list.toggleShowPageNumbers();
      case _Setting.dimInDarkMode:
        list.dimPagesInDarkMode = value as bool;
      case _Setting.comicWidth:
        list.verticalListWidthRatio = value as double;
      case _Setting.scrollDistance:
        prefs.slipFactor = value as double;
      case _Setting.pageAnimation:
        prefs.enablePageAnimation = value as bool;
      case _Setting.volumePaging:
        final enabled = value as bool;
        prefs.enableVolume = enabled;
        if (enabled) {
          reader.volumeController.startListening(
            volumeUpAction: reader.volumeUpAction,
            volumeDownAction: reader.volumeDownAction,
          );
        } else {
          reader.volumeController.stopListening();
        }
      case _Setting.tapPaging:
        prefs.enableGesture = value as bool;
      case _Setting.verticalMenuArea:
        prefs.verticalCenterFraction = value as double;
      case _Setting.horizontalMenuArea:
        prefs.horizontalCenterFraction = value as double;
      case _Setting.preloadCount:
        final count = (value as double).round();
        prefs.preloadImageCount = count;
        reader.preloadController.maxPreloadCount = count;
    }
  }
}

/// Flutter fallback for platforms other than iOS.
class ReaderSettings extends StatefulWidget {
  const ReaderSettings({super.key, this.scrollController});
  final ScrollController? scrollController;

  @override
  State<ReaderSettings> createState() => _ReaderSettingsState();
}

class _ReaderSettingsState extends State<ReaderSettings> {
  Widget _field(ReaderSettingsModel model, _Field field) {
    final slider = field.slider;
    final value = model._value(field);
    void changed(Object? value) =>
        setState(() => model.change(field.id.name, value));
    if (slider == null) {
      return CupertinoListTile(
        title: Text(field.title),
        trailing: CupertinoSwitch(value: value as bool, onChanged: changed),
      );
    }
    final number = value as double;
    return IosSliderSetting(
      title: field.title,
      description: slider.description,
      valueLabel: slider.label(number),
      value: number,
      min: slider.min,
      max: slider.max,
      divisions: slider.steps,
      minimumLabel: slider.label(slider.min, endpoint: true),
      maximumLabel: slider.label(slider.max, endpoint: true),
      onChanged: changed,
    );
  }

  @override
  Widget build(BuildContext context) {
    final model = ReaderSettingsModel(context.reader, context.stateWatcher);
    final groupedColor = CupertinoColors.systemGroupedBackground.resolveFrom(
      context,
    );
    return ColoredBox(
      color: groupedColor,
      child: SafeArea(
        top: false,
        left: false,
        right: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 10, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        '阅读设置',
                        style: CupertinoTheme.of(context)
                            .textTheme
                            .navTitleTextStyle,
                      ),
                    ),
                  ),
                  CupertinoButton(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    minimumSize: const Size(44, 44),
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('完成'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                controller: widget.scrollController,
                padding: const EdgeInsets.only(top: 8, bottom: 8),
                children: [
                  for (final (title, fields) in _groups)
                    CupertinoListSection.insetGrouped(
                      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      header: Text(
                        title,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                          color: CupertinoColors.secondaryLabel.resolveFrom(
                            context,
                          ),
                        ),
                      ),
                      hasLeading: false,
                      children: [
                        for (final field in fields) _field(model, field),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
