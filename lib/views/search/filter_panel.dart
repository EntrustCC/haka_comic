import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoColors;
import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/config/app_config.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/utils/extension.dart';
import 'package:haka_comic/views/settings/blacklist.dart' as blacklist;
import 'package:go_router/go_router.dart';

final allCategories = blacklist.categories;

typedef FilterCallback =
    void Function({
      required ComicSortType type,
      required Set<String> categories,
    });

class FilterPanel extends StatefulWidget {
  const FilterPanel({
    super.key,
    required this.sortType,
    required this.categories,
    required this.onFilter,
  });

  final ComicSortType sortType;
  final Set<String> categories;
  final FilterCallback onFilter;

  @override
  State<FilterPanel> createState() => _FilterPanelState();
}

class _FilterPanelState extends State<FilterPanel> {
  late ComicSortType _sortType;
  late Set<String> _blockedCategories;
  late Set<String> _selectedCategories;

  @override
  void initState() {
    super.initState();
    _sortType = widget.sortType;
    _blockedCategories = AppConf().blacklist.toSet();
    _selectedCategories = widget.categories.difference(_blockedCategories);
  }

  bool get _hasChanges =>
      _sortType != widget.sortType ||
      !_sameCategories(_selectedCategories, widget.categories);

  void _setSortType(ComicSortType type) {
    if (_sortType == type) return;
    setState(() => _sortType = type);
  }

  void _toggleCategory(String category, bool selected) {
    setState(() {
      if (selected) {
        _selectedCategories.add(category);
      } else {
        _selectedCategories.remove(category);
      }
    });
  }

  void _clearCategories() {
    if (_selectedCategories.isEmpty) return;
    setState(_selectedCategories.clear);
  }

  void _apply() {
    widget.onFilter(type: _sortType, categories: Set.of(_selectedCategories));
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final height = context.height;
    final isDark = context.brightness == Brightness.dark;

    return AlertDialog(
      insetPadding: const EdgeInsets.all(20),
      backgroundColor: isDark ? AppTheme.darkCardBackground : AppTheme.cardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.sectionRadius + 4),
      ),
      title: const Text('筛选', style: AppTheme.title),
      contentPadding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
      content: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 520, maxHeight: height * 0.66),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _FilterSummary(
                sortTitle: _sortType.title,
                selectedCount: _selectedCategories.length,
              ),
              const SizedBox(height: 22),
              const _SectionHeader(icon: Icons.sort_rounded, title: '排序方式'),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final type in ComicSortType.values)
                    _SortChip(
                      type: type,
                      selected: _sortType == type,
                      onSelected: () => _setSortType(type),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              _SectionHeader(
                icon: Icons.category_outlined,
                title: '限定分类',
                trailing: TextButton.icon(
                  onPressed: _selectedCategories.isEmpty
                      ? null
                      : _clearCategories,
                  icon: const Icon(Icons.clear_all_rounded, size: 18),
                  label: const Text('清空'),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _IosFilterChip(
                    label: '不限分类',
                    selected: _selectedCategories.isEmpty,
                    onTap: _clearCategories,
                  ),
                  for (final category in allCategories)
                    if (!_blockedCategories.contains(category))
                      _IosFilterChip(
                        label: category,
                        selected: _selectedCategories.contains(category),
                        onTap: () => _toggleCategory(
                          category,
                          !_selectedCategories.contains(category),
                        ),
                      ),
                ],
              ),
            ],
          ),
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      actions: [
        TextButton(onPressed: () => context.pop(), child: const Text('取消')),
        FilledButton(
          onPressed: _hasChanges ? _apply : null,
          child: const Text('应用'),
        ),
      ],
    );
  }
}

bool _sameCategories(Set<String> a, Set<String> b) {
  return a.length == b.length && a.containsAll(b);
}

/// iOS 中性胶囊选择器。
///
/// 未选中：`systemFill` 灰底 + 主文本色。
/// 选中：主色底 + 白字（iOS 里唯一允许的"满色"填充，因为它表示明确的选择态）。
class _IosFilterChip extends StatelessWidget {
  const _IosFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = context.brightness == Brightness.dark;
    final tint = context.colorScheme.primary;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(99),
          color: selected
              ? tint
              : (isDark ? AppTheme.darkFill : AppTheme.fill),
        ),
        child: Text(
          label,
          style: AppTheme.subhead.copyWith(
            fontSize: 13,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            color: selected
                ? CupertinoColors.white
                : (isDark ? AppTheme.darkLabel : AppTheme.label),
          ),
        ),
      ),
    );
  }
}

class _FilterSummary extends StatelessWidget {
  const _FilterSummary({required this.sortTitle, required this.selectedCount});

  final String sortTitle;
  final int selectedCount;

  @override
  Widget build(BuildContext context) {
    final isDark = context.brightness == Brightness.dark;
    final categoryText = selectedCount == 0 ? '不限分类' : '$selectedCount 个分类';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkFill : AppTheme.fill,
        borderRadius: BorderRadius.circular(AppTheme.sectionRadius),
      ),
      child: Row(
        children: [
          Icon(
            Icons.filter_alt_rounded,
            size: 18,
            color: context.colorScheme.primary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '$sortTitle · $categoryText',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.subhead.copyWith(
                color: isDark ? AppTheme.darkLabel : AppTheme.label,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.icon,
    required this.title,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 17, color: context.colorScheme.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: AppTheme.sectionHeader.copyWith(
              color: context.brightness == Brightness.dark
                  ? AppTheme.darkSecondaryLabel
                  : AppTheme.secondaryLabel,
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class _SortChip extends StatelessWidget {
  const _SortChip({
    required this.type,
    required this.selected,
    required this.onSelected,
  });

  final ComicSortType type;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return _IosFilterChip(
      label: type.title,
      selected: selected,
      onTap: onSelected,
    );
  }
}
