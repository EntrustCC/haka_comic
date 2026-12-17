import 'package:cupertino_ui/cupertino_ui.dart';

/// 阅读底部表单内的设置行。用 Flutter 绘制滑块，避免裁切/滚动经过独立 UIKit 图层。
class IosSliderSetting extends StatelessWidget {
  const IosSliderSetting({
    super.key,
    required this.title,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
    required this.minimumLabel,
    required this.maximumLabel,
    this.description,
  });

  final String title;
  final String valueLabel;
  final String? description;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;
  final String minimumLabel;
  final String maximumLabel;

  @override
  Widget build(BuildContext context) {
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 4,
              children: [
                Text(title, style: const TextStyle(fontSize: 17)),
                Text(
                  valueLabel,
                  style: TextStyle(fontSize: 15, color: secondary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Semantics(
            label: title,
            value: valueLabel,
            child: SizedBox(
              height: 44,
              width: double.infinity,
              child: CupertinoSlider(
                value: value.clamp(min, max),
                min: min,
                max: max,
                divisions: divisions,
                onChanged: onChanged,
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                minimumLabel,
                style: TextStyle(fontSize: 12, color: secondary),
              ),
              Text(
                maximumLabel,
                style: TextStyle(fontSize: 12, color: secondary),
              ),
            ],
          ),
          if (description case final description?) ...[
            const SizedBox(height: 8),
            Text(
              description,
              style: TextStyle(fontSize: 13, height: 1.4, color: secondary),
            ),
          ],
        ],
      ),
    );
  }
}
