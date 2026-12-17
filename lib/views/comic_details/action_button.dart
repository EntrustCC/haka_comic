import 'package:material_ui/material_ui.dart';
import 'package:cc_comic/theme/app_theme.dart';

class DetailAction extends StatelessWidget {
  const DetailAction({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.selected = false,
    this.hint,
  });
  final String label;
  final Widget icon;
  final VoidCallback? onPressed;
  final bool selected;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final color = onPressed == null
        ? Theme.of(context).disabledColor
        : selected
        ? colors.primary
        : colors.onSurface;
    return Semantics(
      button: true,
      onTap: onPressed,
      enabled: onPressed != null,
      selected: selected,
      label: hint ?? label,
      child: ExcludeSemantics(
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 3),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconTheme(
                  data: IconThemeData(color: color, size: 23),
                  child: icon,
                ),
                const SizedBox(height: 5),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: AppTheme.sectionHeader.copyWith(
                    color: color,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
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
