import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoActivityIndicator;
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/network/http.dart';
import 'package:haka_comic/utils/extension.dart';
import 'package:haka_comic/utils/log.dart';
import 'package:haka_comic/utils/request/request.dart';
import 'package:haka_comic/views/search/item.dart';

class HotSearchWords extends StatefulWidget {
  const HotSearchWords({super.key, required this.onSearch});

  final ValueChanged<String> onSearch;

  @override
  State<HotSearchWords> createState() => _HotSearchWordsState();
}

class _HotSearchWordsState extends State<HotSearchWords> with RequestMixin {
  final _handler = fetchHotSearchWords.useRequest(
    onSuccess: (data) {
      Log.i('Fetch hot search words success', data.toString());
    },
    onError: (e) {
      Log.e('Fetch hot search words error', error: e);
    },
  );

  @override
  List<RequestHandler> registerHandler() => [_handler];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            '热门搜索',
            style: AppTheme.title.copyWith(
              color: context.colorScheme.onSurface,
            ),
          ),
        ),
        const SizedBox(height: 8),
        switch (_handler.state) {
          Success(:final data) when data.keywords.isNotEmpty => Wrap(
            spacing: 8,
            children: [
              for (final word in data.keywords)
                Item(title: word, onTap: () => widget.onSearch(word)),
            ],
          ),
          Success() => const Text('暂无热门搜索'),
          Error() => TextButton(
            onPressed: _handler.refresh,
            child: const Text('重新加载热门搜索'),
          ),
          _ => const Center(child: CupertinoActivityIndicator()),
        },
      ],
    );
  }
}
