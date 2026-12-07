import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/utils/extension.dart';
import 'package:haka_comic/utils/request/request.dart';

class CommentInput extends StatefulWidget {
  const CommentInput({super.key, required this.id, required this.handler});

  final String id;

  final RequestHandlerWithParams<void, SendCommentPayload> handler;

  @override
  State<CommentInput> createState() => _CommentInputState();
}

class _CommentInputState extends State<CommentInput> with RequestMixin {
  late final _handler = widget.handler;
  final _commentController = TextEditingController();

  @override
  List<RequestHandler> registerHandler() => [_handler];

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final content = _commentController.text;
    final bottom = context.viewInsets.bottom;
    final background = CupertinoColors.secondarySystemGroupedBackground
        .resolveFrom(context);

    // 输入框在视图内缩尺寸下容纳键盘，避免键盘遮住发送按钮。
    return Container(
      color: background,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16, 12, 16, 8 + bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CupertinoTextField(
                minLines: 3,
                maxLines: 10,
                padding: const EdgeInsets.all(12),
                placeholder: '写下你的评论…',
                placeholderStyle: TextStyle(
                  color: CupertinoColors.placeholderText.resolveFrom(context),
                ),
                keyboardType: TextInputType.multiline,
                autofocus: true,
                expands: false,
                style: const TextStyle(fontSize: 17, height: 1.4),
                decoration: BoxDecoration(
                  color: CupertinoColors.tertiarySystemFill.resolveFrom(
                    context,
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                controller: _commentController,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  CupertinoButton(
                    minimumSize: const Size(44, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    onPressed: _handler.state.loading
                        ? null
                        : () => context.pop(),
                    child: const Text('取消'),
                  ),
                  const Spacer(),
                  CupertinoButton.tinted(
                    minimumSize: const Size(64, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    onPressed: content.isEmpty || _handler.state.loading
                        ? null
                        : _send,
                    child: _handler.state.loading
                        ? const CupertinoActivityIndicator()
                        : const Text('发送'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _send() {
    final content = _commentController.text;
    if (content.isEmpty) return;
    _handler.run(SendCommentPayload(id: widget.id, content: content));
  }
}
