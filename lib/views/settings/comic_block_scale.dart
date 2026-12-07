import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart' show Icons;
import 'package:haka_comic/config/app_config.dart';

class ComicBlockScale extends StatefulWidget {
  const ComicBlockScale({super.key});

  @override
  State<ComicBlockScale> createState() => _ComicBlockScaleState();
}

class _ComicBlockScaleState extends State<ComicBlockScale> {
  double _scale = AppConf().scale;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 11, 16, 10),
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                Icons.grid_3x3_outlined,
                size: 20,
                color: CupertinoTheme.of(context).primaryColor,
              ),
              const SizedBox(width: 16),
              const Expanded(
                child: Text('简洁漫画块大小', style: TextStyle(fontSize: 17)),
              ),
              Text(
                _scale.toStringAsFixed(1),
                style: TextStyle(
                  fontSize: 16,
                  color: CupertinoColors.secondaryLabel.resolveFrom(context),
                ),
              ),
            ],
          ),
          CupertinoSlider(
            value: _scale * 10,
            max: 20,
            min: 5,
            divisions: 15,
            onChanged: (double value) {
              setState(() {
                _scale = value / 10;
                AppConf().scale = value / 10;
              });
            },
          ),
        ],
      ),
    );
  }
}
