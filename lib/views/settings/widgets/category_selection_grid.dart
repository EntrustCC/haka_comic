import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/utils/extension.dart';

class CategorySelectionGrid extends StatelessWidget {
  const CategorySelectionGrid({
    super.key,
    required this.categories,
    required this.selected,
    required this.onChanged,
  });

  final List<String> categories;
  final List<String> selected;
  final void Function(String, bool) onChanged;

  @override
  Widget build(BuildContext context) {
    final font = MediaQuery.textScalerOf(context).scale(16);
    return LayoutBuilder(
      builder: (context, constraints) {
        final count = ((constraints.maxWidth - 20) / (70 + font * 4.5))
            .floor()
            .clamp(1, 6);
        return GridView.builder(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          itemCount: categories.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: count,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            mainAxisExtent: (font * 2.7 + 26).clamp(72.0, double.infinity),
          ),
          itemBuilder: (context, index) {
            final item = categories[index];
            final checked = selected.contains(item);
            return _CategoryTile(
              title: item,
              selected: checked,
              onTap: () => onChanged(item, !checked),
            );
          },
        );
      },
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.title,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final isDark = context.brightness == Brightness.dark;
    final textStyle = AppTheme.rowTitle.copyWith(
      color: selected
          ? colorScheme.primary
          : (isDark ? AppTheme.darkLabel : AppTheme.label),
      fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
    );

    return Semantics(
      checked: selected,
      child: Material(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.coverRadius + 2),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppTheme.coverRadius + 2),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppTheme.coverRadius + 2),
              border: Border.all(
                color: selected ? colorScheme.primary : Colors.transparent,
                width: AppTheme.hairline * 3,
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textStyle,
                  ),
                ),
                const SizedBox(width: 10),
                Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: selected
                      ? colorScheme.primary
                      : (isDark
                            ? AppTheme.darkSecondaryLabel
                            : AppTheme.secondaryLabel),
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
