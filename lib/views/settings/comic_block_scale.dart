import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:haka_comic/config/app_config.dart';
import 'package:haka_comic/widgets/ios/ios_slider_setting.dart';

class ComicBlockScale extends StatefulWidget {
  const ComicBlockScale({super.key});

  @override
  State<ComicBlockScale> createState() => _ComicBlockScaleState();
}

class _ComicBlockScaleState extends State<ComicBlockScale> {
  double _scale = AppConf().scale;

  @override
  Widget build(BuildContext context) => IosSliderSetting(
    title: '简洁漫画块大小',
    valueLabel: '${_scale.toStringAsFixed(1)} 倍',
    value: _scale,
    min: 0.5,
    max: 2,
    divisions: 15,
    minimumLabel: '0.5 倍',
    maximumLabel: '2.0 倍',
    onChanged: (value) {
      setState(() => _scale = value);
      AppConf().scale = value;
    },
  );
}
