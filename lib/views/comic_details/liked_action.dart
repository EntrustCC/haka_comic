import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:haka_comic/network/http.dart';
import 'package:haka_comic/utils/log.dart';
import 'package:haka_comic/utils/request/request.dart';
import 'package:haka_comic/widgets/toast.dart';

class LikedAction extends StatefulWidget {
  const LikedAction({super.key, required this.id, required this.isLiked});

  final String id;
  final bool isLiked;

  @override
  State<LikedAction> createState() => _LikedActionState();
}

class _LikedActionState extends State<LikedAction> {
  late bool _isLiked = widget.isLiked;
  bool _busy = false;
  late final _handler = likeComic.useRequest(
    manual: true,
    onError: (error, _) => Log.e('Like comic error', error: error),
  );

  Future<void> _handlePress() async {
    if (_busy) return;
    final previous = _isLiked;
    setState(() {
      _busy = true;
      _isLiked = !previous;
    });
    await _handler.run(widget.id);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (_handler.state.hasError) _isLiked = previous;
    });
    if (_handler.state.hasError) Toast.show(message: '点赞失败，请重试');
  }

  @override
  Widget build(BuildContext context) => Semantics(
    toggled: _isLiked,
    child: CupertinoButton(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      minimumSize: const Size(44, 44),
      onPressed: _busy ? null : _handlePress,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _isLiked ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
            size: 18,
          ),
          const SizedBox(width: 6),
          Text(_isLiked ? '已点赞' : '点赞', style: const TextStyle(fontSize: 14)),
        ],
      ),
    ),
  );
}
