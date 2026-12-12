import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/utils/extension.dart';
import 'package:haka_comic/views/reader/providers/reader_provider.dart';
import 'package:haka_comic/widgets/ios/transparency.dart';

class ReaderPageNoTag extends StatelessWidget {
  const ReaderPageNoTag({super.key});

  @override
  Widget build(BuildContext context) {
    if (context.selector((p) => p.showToolbar)) return const SizedBox.shrink();
    final title = context.selector((p) => p.chapter.title);
    final range = context.selector((p) => p.pageRange(p.pageNo));
    final total = context.selector((p) => p.images.length);
    if (total == 0) return const SizedBox.shrink();
    return Positioned(
      left: context.left + 12,
      bottom: context.bottom + 10,
      child: IgnorePointer(
        child: RepaintBoundary(
          child: Container(
            constraints: BoxConstraints(maxWidth: context.width * .68),
            decoration: BoxDecoration(
              color: ReduceTransparency.of(context)
                  ? Colors.black
                  : const Color(0xB3000000),
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            child: Text(
              '$range / $total  ·  $title',
              semanticsLabel: '$title，第 $range 页，共 $total 页',
              textDirection: TextDirection.ltr,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
