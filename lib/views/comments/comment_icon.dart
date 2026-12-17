import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoActivityIndicator;
import 'package:material_ui/material_ui.dart';
import 'package:cc_comic/theme/app_theme.dart';

class CommentIcon extends StatelessWidget {
  const CommentIcon({
    super.key,
    required this.onTap,
    required this.icon,
    required this.label,
    this.loading = false,
    this.selected = false,
    this.semanticsLabel,
  });

  final VoidCallback? onTap;
  final bool loading;
  final bool selected;
  final IconData icon;
  final String label;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final color = selected ? colors.primary : colors.onSurfaceVariant;
    return Semantics(
      button: true,
      enabled: !loading && onTap != null,
      onTap: loading ? null : onTap,
      selected: selected ? true : null,
      label: semanticsLabel ?? label,
      child: ExcludeSemantics(
        child: InkWell(
          onTap: loading ? null : onTap,
          borderRadius: BorderRadius.circular(12),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (loading)
                  const CupertinoActivityIndicator(radius: 8)
                else
                  Icon(icon, size: 17, color: color),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    label,
                    style: AppTheme.subhead.copyWith(color: color),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
