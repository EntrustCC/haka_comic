import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:haka_comic/widgets/ios/ios_slider.dart';

/// 标题、当前值和范围说明统一布局，滑块保留完整的系统触控高度。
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
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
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
          const SizedBox(height: 8),
          IosSlider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            label: title,
            valueLabel: valueLabel,
            onChanged: onChanged,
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
