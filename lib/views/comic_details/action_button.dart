import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/theme/app_theme.dart';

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
      enabled: onPressed != null,
      selected: selected,
      label: hint ?? label,
      child: ExcludeSemantics(
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconTheme(
                  data: IconThemeData(color: color, size: 22),
                  child: icon,
                ),
                const SizedBox(height: 5),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: AppTheme.sectionHeader.copyWith(
                    color: color,
                    fontWeight: FontWeight.w500,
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
