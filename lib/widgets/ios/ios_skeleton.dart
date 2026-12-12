import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/utils/extension.dart';

/// iOS 风格的呼吸骨架块。
///
/// 相比 Material 的 `CircularProgressIndicator`，骨架屏能保持布局稳定，
/// 加载完成后不会有跳动，这是 iOS 应用的通行做法。
class IosSkeleton extends StatefulWidget {
  const IosSkeleton({
    super.key,
    this.width,
    this.height,
    this.borderRadius,
    this.shape = BoxShape.rectangle,
  });

  final double? width;
  final double? height;
  final BorderRadius? borderRadius;
  final BoxShape shape;

  @override
  State<IosSkeleton> createState() => _IosSkeletonState();
}

class _IosSkeletonState extends State<IosSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.brightness == Brightness.dark;
    final base = isDark ? AppTheme.darkFill : AppTheme.fill;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        // 0.55 → 1.0 之间呼吸，避免完全消失造成闪烁。
        final t = 0.55 + 0.45 * Curves.easeInOut.transform(_controller.value);
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: base.withValues(alpha: base.a * t),
            shape: widget.shape,
            borderRadius: widget.shape == BoxShape.circle
                ? null
                : (widget.borderRadius ??
                      BorderRadius.circular(AppTheme.coverRadius)),
          ),
        );
      },
    );
  }
}

/// 漫画列表的骨架占位行。复刻 `ListItem` 的布局，让加载态与真实内容同构。
class IosComicRowSkeleton extends StatelessWidget {
  const IosComicRowSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const IosSkeleton(width: 62, height: 90),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 2),
                const IosSkeleton(width: double.infinity, height: 13),
                const SizedBox(height: 8),
                IosSkeleton(
                  width: MediaQuery.sizeOf(context).width * 0.42,
                  height: 13,
                ),
                const SizedBox(height: 10),
                const Row(
                  children: [
                    IosSkeleton(
                      width: 38,
                      height: 17,
                      borderRadius: BorderRadius.all(Radius.circular(4)),
                    ),
                    SizedBox(width: 5),
                    IosSkeleton(
                      width: 32,
                      height: 17,
                      borderRadius: BorderRadius.all(Radius.circular(4)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const IosSkeleton(width: 70, height: 10),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
