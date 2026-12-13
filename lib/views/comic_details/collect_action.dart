import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:haka_comic/network/http.dart';
import 'package:haka_comic/utils/log.dart';
import 'package:haka_comic/utils/request/request.dart';
import 'package:haka_comic/widgets/ios/ios_pill_button.dart';
import 'package:haka_comic/widgets/toast.dart';

class CollectAction extends StatefulWidget {
  const CollectAction({super.key, required this.id, required this.isFavorite});

  final String id;
  final bool isFavorite;

  @override
  State<CollectAction> createState() => _CollectActionState();
}

class _CollectActionState extends State<CollectAction> {
  late bool _isFavorite = widget.isFavorite;
  bool _busy = false;
  late final _handler = favoriteComic.useRequest(
    manual: true,
    onError: (error, _) => Log.e('Favorite comic error', error: error),
  );

  Future<void> _handlePress() async {
    if (_busy) return;
    final previous = _isFavorite;
    setState(() {
      _busy = true;
      _isFavorite = !previous;
    });
    await _handler.run(widget.id);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (_handler.state.hasError) _isFavorite = previous;
    });
    if (_handler.state.hasError) Toast.show(message: '收藏失败，请重试');
  }

  @override
  Widget build(BuildContext context) => IosPillButton(
    label: _isFavorite ? '已收藏' : '收藏',
    systemImage: _isFavorite ? 'star.fill' : 'star',
    selected: _isFavorite,
    onPressed: _busy ? null : _handlePress,
  );
}
