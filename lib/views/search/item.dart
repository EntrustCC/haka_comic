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
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Ink(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
              decoration: BoxDecoration(
                color: color ?? context.colorScheme.surface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: AppTheme.subhead.copyWith(
                  color: context.colorScheme.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
