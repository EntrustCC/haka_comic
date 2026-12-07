import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/utils/extension.dart';

class Item extends StatelessWidget {
  const Item({super.key, required this.title, this.onTap, this.color});

  final String title;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final isDark = context.brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: color ?? (isDark ? AppTheme.darkFill : AppTheme.fill),
          borderRadius: BorderRadius.circular(AppTheme.coverRadius + 2),
        ),
        child: Text(
          title,
          style: AppTheme.subhead.copyWith(
            fontSize: 13,
            color: isDark ? AppTheme.darkLabel : AppTheme.label,
          ),
        ),
      ),
    );
  }
}
