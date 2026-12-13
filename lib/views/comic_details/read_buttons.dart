import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:haka_comic/widgets/ios/ios_glass_button.dart';
import 'package:haka_comic/database/read_record_helper.dart';
import 'package:haka_comic/views/comic_details/types.dart';

class ComicReadButtons extends StatelessWidget {
  const ComicReadButtons({
    super.key,
    required this.readRecord,
    required this.onStartRead,
    this.enabled = true,
    required this.onShowChapters,
  });

  final ComicReadRecord? readRecord;
  final ReadCallback onStartRead;
  final bool enabled;
  final VoidCallback onShowChapters;

  static double heightOf(BuildContext context) =>
      math.max(52.0, MediaQuery.textScalerOf(context).scale(17) * 1.4 + 20);

  @override
  Widget build(BuildContext context) {
    final height = heightOf(context);
    return Row(
      spacing: 12,
      children: [
        IosGlassButton(
          label: '目录',
          systemImage: 'list.bullet',
          minimumHeight: height,
          onPressed: enabled ? onShowChapters : null,
        ),
        Expanded(
          child: IosGlassButton(
            label: readRecord == null ? '开始阅读' : '继续阅读',
            systemImage: readRecord == null ? 'book' : 'play.fill',
            prominent: true,
            fontSize: 17,
            minimumHeight: height,
            onPressed: !enabled
                ? null
                : readRecord == null
                ? () => onStartRead()
                : () => onStartRead(
                    chapterId: readRecord!.chapterId,
                    pageNo: readRecord!.pageNo,
                  ),
          ),
        ),
      ],
    );
  }
}
