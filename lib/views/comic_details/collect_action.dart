import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/providers/user_provider.dart';
import 'package:haka_comic/utils/log.dart';
import 'package:haka_comic/utils/request/request.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:haka_comic/views/comic_details/action_button.dart';
import 'package:haka_comic/widgets/toast.dart';

class CollectAction extends StatefulWidget {
  const CollectAction({super.key, required this.id, required this.isFavorite});

  final String id;

  final bool isFavorite;

  @override
  State<CollectAction> createState() => _CollectActionState();
}

class _CollectActionState extends State<CollectAction>
    with SingleTickerProviderStateMixin {
  late bool _isFavorite;
  late AnimationController _controller;
  late Animation<double> _animation;

  late final handler = context.userReader.toggleFavorite.useRequest(
    manual: true,
    onSuccess: (data, _) {
      Log.i('Favorite comic success', data.action);
    },
    onError: (e, _) {
      Log.e('Favorite comic error', error: e);
      if (!mounted) return;
      Toast.show(message: '收藏失败');
      setState(() {
        _isFavorite = !_isFavorite;
      });
    },
  );

  @override
  void initState() {
    super.initState();

    _isFavorite = widget.isFavorite;

    _controller = AnimationController(
      duration: const Duration(milliseconds: 250),
      vsync: this,
    );

    _animation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.3), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 1.3, end: 1.0), weight: 1),
    ]).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handlePress() {
    if (handler.state.loading) return;
    setState(() {
      _isFavorite = !_isFavorite;
    });
    if (!MediaQuery.disableAnimationsOf(context)) _controller.forward(from: 0);

    handler.run(widget.id);
  }

  @override
  Widget build(BuildContext context) {
    return DetailAction(
      label: _isFavorite ? '已收藏' : '收藏',
      selected: _isFavorite,
      onPressed: _handlePress,
      icon: ScaleTransition(
        scale: _animation,
        child: Icon(
          _isFavorite ? CupertinoIcons.bookmark_fill : CupertinoIcons.bookmark,
        ),
      ),
    );
  }
}
