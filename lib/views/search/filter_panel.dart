import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/config/app_config.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/utils/extension.dart';
import 'package:haka_comic/views/settings/blacklist.dart' as blacklist;

final allCategories = blacklist.categories;

typedef ComicFilterCallback = void Function({
  required ComicSortType type,
  required Set<String> categories,
});

Future<void> showComicFilter(
  BuildContext context, {
  required ComicSortType sort,
  required Set<String> categories,
  required ComicFilterCallback onFilter,
}) {
  final panel = FilterPanel(
    sortType: sort,
    categories: categories,
    onFilter: onFilter,
  );
  if (MediaQuery.sizeOf(context).width > 600) {
    return showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540, maxHeight: 640),
          child: panel,
        ),
      ),
    );
  }
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    clipBehavior: Clip.antiAlias,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => FractionallySizedBox(heightFactor: 0.9, child: panel),
  );
}

class FilterPanel extends StatefulWidget {
  const FilterPanel({
    super.key,
    required this.sortType,
    required this.categories,
    required this.onFilter,
  });

  final ComicSortType sortType;
  final Set<String> categories;
  final ComicFilterCallback onFilter;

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
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final count = _selectedCategories.length;
    return Material(
      color: colors.surface,
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: () => Navigator.maybePop(context),
                    child: const Text('取消'),
                  ),
                  Flexible(
                    child: Semantics(
                      header: true,
                      child: Text(
                        '筛选',
                        style: AppTheme.title.copyWith(color: colors.onSurface),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _hasChanges ? _apply : null,
                    child: const Text(
                      '应用',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        '排序方式',
                        style: AppTheme.title.copyWith(color: colors.onSurface),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final type in ComicSortType.values)
                          _Choice(
                            label: type.title,
                            selected: _sortType == type,
                            onTap: () => _setSortType(type),
                          ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: Semantics(
                            header: true,
                            liveRegion: true,
                            child: Text(
                              count == 0 ? '分类' : '已选 $count 个分类',
                              style: AppTheme.title.copyWith(
                                color: colors.onSurface,
                              ),
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: count == 0 ? null : _clearCategories,
                          child: const Text('清空'),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _Choice(
                          label: '不限分类',
                          selected: count == 0,
                          onTap: _clearCategories,
                        ),
                        for (final name in allCategories)
                          if (!_blockedCategories.contains(name))
                            _Choice(
                              label: name,
                              selected: _selectedCategories.contains(name),
                              onTap: () => _toggleCategory(
                                name,
                                !_selectedCategories.contains(name),
                              ),
                            ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

bool _sameCategories(Set<String> a, Set<String> b) =>
    a.length == b.length && a.containsAll(b);

class _Choice extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? colors.primary : colors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (selected) ...[
                    Icon(
                      CupertinoIcons.check_mark,
                      size: 15,
                      color: colors.onPrimary,
                    ),
                    const SizedBox(width: 5),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      style: AppTheme.subhead.copyWith(
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: selected ? colors.onPrimary : colors.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
