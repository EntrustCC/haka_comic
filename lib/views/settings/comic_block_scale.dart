import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:haka_comic/widgets/ios/ios_slider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/config/app_config.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/widgets/ios/ios_list_tile.dart';

class ComicBlockScale extends StatefulWidget {
  const ComicBlockScale({super.key});

  @override
  State<ComicBlockScale> createState() => _ComicBlockScaleState();
}

class _ComicBlockScaleState extends State<ComicBlockScale> {
  double _scale = AppConf().scale.clamp(.5, 2.0);

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IosListTile(
          leading: CupertinoIcons.square_grid_2x2,
          title: '封面大小',
          value: '${(_scale * 100).round()}%',
          showChevron: false,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, AppTheme.sectionInset, 6),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  label: '封面大小',
                  child: SizedBox(
                    height: 44,
                    child: IosSlider(
                      label: '封面大小',
                      valueLabel: '${(_scale * 100).round()}%',
                      value: _scale,
                      min: .5,
                      max: 2,
                      divisions: 15,
                      onChanged: (value) {
                        final scale = (value * 10).round() / 10;
                        if (scale == _scale) return;
                        setState(() => _scale = scale);
                        AppConf().scale = scale;
                      },
                    ),
                  ),
                ),
              ),
              TextButton(
                onPressed: _scale == 1
                    ? null
                    : () {
                        setState(() => _scale = 1);
                        AppConf().scale = 1;
                      },
                child: const Text('重置'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
