import 'package:material_ui/material_ui.dart';
import 'package:haka_comic/network/http.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/views/comments/comment_list.dart';
import 'package:haka_comic/views/comments/comment_tile.dart';

class SubCommentsPage extends StatelessWidget {
  const SubCommentsPage({
    super.key,
    required this.comment,
    this.onTotal,
    this.fetch = fetchSubComments,
    this.post = sendReply,
  });

  factory SubCommentsPage.fromExtra(Object? extra) => extra is ThreadLink
      ? SubCommentsPage(comment: extra.comment, onTotal: extra.onTotal)
      : SubCommentsPage(comment: extra as Comment);

  final Comment comment;
  final ValueChanged<int>? onTotal;
  final Future<SubCommentsResponse> Function(SubCommentsPayload) fetch;
  final Future<void> Function(SendCommentPayload) post;

  @override
  Widget build(BuildContext context) => CommentList(
    key: ValueKey(comment.id),
    title: '回复详情',
    noun: '回复',
    original: comment,
    onTotal: onTotal,
    load: (page) async {
      final data = (await fetch(SubCommentsPayload(id: comment.id, page: page)))
          .comments;
      return (
        items: data.docs.map(CommentEntry.fromReply).toList(),
        total: data.total,
        pages: data.pages,
      );
    },
    send: (text) => post(SendCommentPayload(id: comment.id, content: text)),
  );
}
