import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/network/http.dart';
import 'package:haka_comic/utils/log.dart';
import 'package:haka_comic/utils/request/request.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:haka_comic/views/comic_details/action_button.dart';
import 'package:haka_comic/widgets/toast.dart';

class LikedAction extends StatefulWidget {
  const LikedAction({
    super.key,
    required this.id,
    required this.isLiked,
    this.onChanged,
  });

  final String id;

  final bool isLiked;
  final ValueChanged<bool>? onChanged;

  @override
  State<LikedAction> createState() => _LikedActionState();
}

class _LikedActionState extends State<LikedAction>
    with SingleTickerProviderStateMixin {
  late bool _isLiked;
  late AnimationController _controller;
  late Animation<double> _animation;

  late final handler = likeComic.useRequest(
    onSuccess: (data, _) {
      Log.i('Like comic success', data.action);
    },
    onError: (e, _) {
      Log.e('Like comic error', error: e);
      if (!mounted) return;
      Toast.show(message: '点赞失败');
      setState(() {
        _isLiked = !_isLiked;
      });
      widget.onChanged?.call(_isLiked);
    },
  );

  @override
  void initState() {
    super.initState();

    _isLiked = widget.isLiked;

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
      _isLiked = !_isLiked;
    });
    if (!MediaQuery.disableAnimationsOf(context)) _controller.forward(from: 0);

    widget.onChanged?.call(_isLiked);
    handler.run(widget.id);
  }

  @override
  Widget build(BuildContext context) {
    return DetailAction(
      label: '点赞',
      selected: _isLiked,
      onPressed: _handlePress,
      icon: ScaleTransition(
        scale: _animation,
        child: Icon(
          _isLiked ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
        ),
      ),
    );
  }
}
