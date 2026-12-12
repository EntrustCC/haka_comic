import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/widgets/ios/confirm_action.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/providers/search_provider.dart';
import 'package:haka_comic/utils/extension.dart';
import 'package:haka_comic/views/search/item.dart';
import 'package:provider/provider.dart';

class SearchHistory extends StatefulWidget {
  const SearchHistory({super.key, required this.onSearch});

  final ValueChanged<String> onSearch;

  @override
  State<SearchHistory> createState() => _SearchHistoryState();
}

class _SearchHistoryState extends State<SearchHistory> {
  void clear() async {
    final result = await confirmAction(
      context,
      title: '清除所有搜索历史？',
      action: '清除',
    );
    if (result == true) {
      if (mounted) {
        context.read<SearchProvider>().clear();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<String> history = context.watch<SearchProvider>().history;
    return history.isEmpty
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          '搜索历史',
                          style: AppTheme.title.copyWith(
                            color: context.colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ),
                    TextButton(onPressed: clear, child: const Text('清除')),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  children: history
                      .map(
                        (e) => Item(title: e, onTap: () => widget.onSearch(e)),
                      )
                      .toList(),
                ),
              ],
            ),
          );
  }
}
