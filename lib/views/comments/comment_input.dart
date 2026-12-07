import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/utils/extension.dart';
import 'package:haka_comic/utils/request/request.dart';
import 'package:haka_comic/widgets/button.dart';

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
    final isDark = Theme.brightnessOf(context) == Brightness.dark;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(15, 15, 15, 5 + bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 5,
          children: [
            TextField(
              minLines: 3,
              maxLines: 10,
              keyboardType: TextInputType.multiline,
              autofocus: true,
              style: AppTheme.body.copyWith(
                color: isDark ? AppTheme.darkLabel : AppTheme.label,
              ),
              decoration: InputDecoration(
                hintText: '评论',
                hintStyle: AppTheme.body.copyWith(
                  color: isDark
                      ? AppTheme.darkTertiaryLabel
                      : AppTheme.tertiaryLabel,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.sectionRadius),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: isDark ? AppTheme.darkFill : AppTheme.fill,
                contentPadding: const EdgeInsets.all(12),
              ),
              controller: _commentController,
              onChanged: (_) => setState(() {}),
            ),
            Row(
              spacing: 5,
              children: [
                const Spacer(),
                TextButton(
                  onPressed: () => context.pop(),
                  child: const Text('取消'),
                ),
                Button.text(
                  isLoading: _handler.state.loading,
                  onPressed: content.isEmpty
                      ? null
                      : () {
                          _handler.run(
                            SendCommentPayload(id: widget.id, content: content),
                          );
                        },
                  child: const Text('发送'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
