import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoButton, CupertinoColors, CupertinoIcons;
import 'package:cc_comic/theme/app_theme.dart';
import 'package:cc_comic/widgets/ios/ios_grouped_section.dart';
import 'package:material_ui/material_ui.dart';

/// Independent selection rows for both the home and blocked category lists.
class CategorySelectionList extends StatelessWidget {
  const CategorySelectionList({
    super.key,
    required this.title,
    required this.summary,
    required this.categories,
    required this.selected,
    required this.onChanged,
  });

  final String title;
  final String summary;
  final List<String> categories;
  final Set<String> selected;
  final void Function(String, bool) onChanged;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  summary,
                  style: AppTheme.subhead.copyWith(
                    color: CupertinoColors.secondaryLabel.resolveFrom(context),
                  ),
                ),
              ),
            ),
            IosGroupedSection(
              header: title,
              headerStyle: AppTheme.title,
              cornerRadius: 20,
              hasLeading: false,
              children: [
                for (final String item in categories)
                  _CategoryRow(
                    title: item,
                    selected: selected.contains(item),
                    onTap: () => onChanged(item, !selected.contains(item)),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.title,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Semantics(
        checked: selected,
        child: CupertinoButton(
          minimumSize: const Size.fromHeight(44),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          onPressed: onTap,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: AppTheme.rowTitle.copyWith(
                    color: CupertinoColors.label.resolveFrom(context),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox.square(
                dimension: 20,
                child: selected
                    ? Icon(
                        CupertinoIcons.check_mark,
                        size: 17,
                        color: Theme.of(context).colorScheme.primary,
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
