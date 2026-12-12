import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/network/http.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/views/comments/comment_list.dart';
import 'package:haka_comic/views/comments/comment_tile.dart';

const messageBoardId = '5822a6e3ad7ede654696e482';

typedef PreviewChanged = ValueChanged<CommentBatch>;

CommentBatch commentBatch(CommentsResponse response) {
  final data = response.comments;
  return (
    items: data.docs.map(CommentEntry.fromComment).toList(),
    total: data.total,
    pages: data.pages,
  );
}

class CommentsPage extends StatelessWidget {
  const CommentsPage({
    super.key,
    required this.id,
    this.autofocus = false,
    this.onFirstPage,
    this.fetch = fetchComicComments,
    this.post = sendComment,
    this.reply = sendReply,
  });

  final String id;
  final bool autofocus;
  final PreviewChanged? onFirstPage;
  final Future<CommentsResponse> Function(CommentsPayload) fetch;
  final Future<void> Function(SendCommentPayload) post;
  final Future<void> Function(SendCommentPayload) reply;

  @override
  Widget build(BuildContext context) {
    final board = id == messageBoardId;
    return CommentList(
      key: ValueKey(id),
      title: board ? '留言板' : '评论',
      noun: board ? '留言' : '评论',
      threadPath: '/comments/$id/sub_comments',
      autofocus: autofocus,
      onFirstPage: onFirstPage,
      load: (page) async =>
          commentBatch(await fetch(CommentsPayload(id: id, page: page))),
      send: (text) => post(SendCommentPayload(id: id, content: text)),
      reply: reply,
    );
  }
}
