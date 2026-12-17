import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoActivityIndicator, CupertinoIcons, CupertinoTextField;
import 'package:material_ui/material_ui.dart';
import 'package:cc_comic/network/models.dart';
import 'package:cc_comic/theme/app_theme.dart';

class CommentInput extends StatefulWidget {
  const CommentInput({
    super.key,
    required this.placeholder,
    required this.availableHeight,
    required this.send,
    required this.reply,
    required this.onSent,
    this.autofocus = false,
  });

  final String placeholder;
  final double availableHeight;
  final Future<void> Function(String content) send;
  final Future<void> Function(SendCommentPayload payload) reply;
  final ValueChanged<Comment?> onSent;
  final bool autofocus;

  @override
  State<CommentInput> createState() => CommentInputState();
}

class CommentInputState extends State<CommentInput> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  // Each thread keeps its own draft until this page closes.
  final _drafts = <String?, TextEditingValue>{};
  Comment? _target;
  bool _sending = false;
  bool _failed = false;

  void dismissKeyboard() => _focus.unfocus();

  void replyTo(Comment? target) {
    if (_sending) return;
    if (_target?.uid != target?.uid) {
      final key = _target?.uid;
      if (_controller.text.isNotEmpty) {
        _drafts[key] = _controller.value;
      } else {
        _drafts.remove(key);
      }
      _controller.value = _drafts.remove(target?.uid) ?? TextEditingValue.empty;
      setState(() {
        _target = target;
        _failed = false;
      });
    }
    _focus.requestFocus();
  }

  Future<void> _submit() async {
    final text = _controller.text.trim();
    if (_sending || text.isEmpty) return;
    final target = _target;
    setState(() {
      _sending = true;
      _failed = false;
    });
    try {
      if (target != null) {
        await widget.reply(SendCommentPayload(id: target.id, content: text));
      } else {
        await widget.send(text);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _sending = false;
          _failed = true;
        });
      }
      return;
    }
    if (!mounted) return;
    _focus.unfocus();
    _controller.value = _drafts.remove(null) ?? TextEditingValue.empty;
    setState(() {
      _sending = false;
      _target = null;
    });
    widget.onSent(target);
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final compact = widget.availableHeight < 190;
    final short = widget.availableHeight < 320;
    final target = _target;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: compact ? 0 : 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(24),
          border: MediaQuery.highContrastOf(context)
              ? Border.all(color: colors.onSurfaceVariant)
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (target != null && !compact)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 16),
                child: Row(
                  children: [
                    Icon(CupertinoIcons.reply, size: 17, color: colors.primary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '回复 ${target.user.name} · ${target.content}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.subhead.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: '取消回复',
                      onPressed: _sending ? null : () => replyTo(null),
                      icon: const Icon(
                        CupertinoIcons.xmark_circle_fill,
                        size: 19,
                      ),
                    ),
                  ],
                ),
              ),
            if (_failed && !compact)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    '发送失败，请重试',
                    style: AppTheme.subhead.copyWith(color: colors.error),
                  ),
                ),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (compact && target != null)
                  IconButton(
                    tooltip: '取消回复',
                    onPressed: _sending ? null : () => replyTo(null),
                    icon: const Icon(
                      CupertinoIcons.xmark_circle_fill,
                      size: 20,
                    ),
                  ),
                Expanded(
                  child: CupertinoTextField(
                    controller: _controller,
                    focusNode: _focus,
                    autofocus: widget.autofocus,
                    readOnly: _sending,
                    minLines: 1,
                    maxLines: compact
                        ? 1
                        : short
                        ? 2
                        : 4,
                    keyboardType: TextInputType.multiline,
                    textInputAction: TextInputAction.newline,
                    padding: EdgeInsetsDirectional.fromSTEB(
                      compact && target != null ? 0 : 16,
                      compact ? 4 : 12,
                      0,
                      compact ? 4 : 12,
                    ),
                    placeholder: target == null
                        ? widget.placeholder
                        : compact
                        ? '回复 ${target.user.name}…'
                        : '写回复…',
                    placeholderStyle: AppTheme.rowTitle.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                    style: AppTheme.rowTitle.copyWith(color: colors.onSurface),
                    decoration: null,
                  ),
                ),
                const SizedBox(width: 4),
                ValueListenableBuilder(
                  valueListenable: _controller,
                  builder: (_, value, child) => IconButton(
                    tooltip: _failed ? '重试发送' : '发送',
                    onPressed: _sending || value.text.trim().isEmpty
                        ? null
                        : _submit,
                    color: _failed ? colors.error : colors.primary,
                    icon: _sending
                        ? const CupertinoActivityIndicator()
                        : _failed
                        ? const Icon(
                            CupertinoIcons.arrow_clockwise_circle_fill,
                            size: 32,
                          )
                        : const Icon(
                            CupertinoIcons.arrow_up_circle_fill,
                            size: 32,
                          ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
