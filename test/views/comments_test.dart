import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:haka_comic/router/build_side_sheet_route.dart';
import 'package:haka_comic/views/comic_details/comment_preview.dart';
import 'package:haka_comic/network/models.dart' as net;
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/views/comments/comment_list.dart';
import 'package:haka_comic/views/comments/comment_tile.dart';
import 'package:haka_comic/views/comments/comments.dart';
import 'package:haka_comic/views/comments/sub_comments.dart';
import 'package:haka_comic/views/comments/thumb_up.dart';
import 'package:material_ui/material_ui.dart';

net.Comment comment(String id, {String? text, bool pinned = false}) =>
    net.Comment(
      uid: 'uid$id',
      id: 'id$id',
      user: net.Creator(
        id: 'user$id',
        name: '读者$id',
        characters: const [],
        exp: 1,
        gender: '',
        level: 1,
        role: '',
        title: '',
      ),
      content: text ?? '留言内容$id',
      comic: 'comic',
      totalComments: null,
      isTop: pinned,
      hide: false,
      created_at: '2026-12-01T10:00:00Z',
      likesCount: 0,
      commentsCount: 2,
      isLiked: false,
    );

net.CommentsResponse feed(List<net.Comment> items, {int pages = 1}) =>
    net.CommentsResponse(
      comments: net.Comments(
        docs: items,
        total: items.length,
        page: 1,
        pages: pages,
      ),
    );

Future<void> pump(
  WidgetTester tester,
  Widget page, {
  double scale = 1,
  Size size = const Size(390, 844),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.material(Brightness.dark),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: page,
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'board keeps separate drafts and clears only the submitted reply',
    (tester) async {
      final sent = <net.SendCommentPayload>[];
      await pump(
        tester,
        CommentsPage(
          id: messageBoardId,
          fetch: (p) async => feed([comment('1', pinned: true), comment('2')]),
          reply: (p) async {
            sent.add(p);
          },
        ),
      );
      expect(find.text('留言板'), findsOneWidget);
      expect(find.text('置顶'), findsOneWidget);
      final field = find.byType(EditableText);
      await tester.enterText(field, '原稿');
      await tester.tap(find.text('回复').first);
      await tester.pumpAndSettle();
      await tester.enterText(field, '  第一条回复  ');
      await tester.tap(find.byTooltip('取消回复'));
      await tester.pumpAndSettle();
      expect(tester.widget<EditableText>(field).controller.text, '原稿');
      await tester.tap(find.text('回复').last);
      await tester.pumpAndSettle();
      expect(tester.widget<EditableText>(field).controller.text, isEmpty);
      await tester.tap(find.text('回复').first);
      await tester.pumpAndSettle();
      expect(tester.widget<EditableText>(field).controller.text, '  第一条回复  ');
      await tester.tap(find.byTooltip('发送'));
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(sent.single.id, 'id1');
      expect(sent.single.content, '第一条回复');
      expect(find.text('3 条回复'), findsOneWidget);
      expect(tester.widget<EditableText>(field).controller.text, '原稿');
    },
  );

  testWidgets(
    'ignore blank text and rapid sends, recover from failure without losing input',
    (tester) async {
      var calls = 0;
      var loads = 0;
      final pending = Completer<void>();
      await pump(
        tester,
        CommentsPage(
          id: 'comic',
          fetch: (p) async {
            loads++;
            return feed([]);
          },
          post: (p) async {
            if (++calls == 1) await pending.future;
          },
        ),
      );
      final field = find.byType(EditableText);
      await tester.enterText(field, '  ');
      await tester.pump();
      await tester.tap(find.byTooltip('发送'));
      await tester.pump();
      expect(calls, 0);
      expect(find.text('暂时没有评论'), findsOneWidget);
      await tester.enterText(field, '测试');
      await tester.pump();
      await tester.tap(find.byTooltip('发送'));
      await tester.tap(find.byTooltip('发送'));
      expect(calls, 1);
      pending.completeError(StateError('offline'));
      await tester.pumpAndSettle();
      expect(tester.widget<EditableText>(field).controller.text, '测试');
      expect(find.text('发送失败，请重试'), findsOneWidget);
      await tester.tap(find.byTooltip('重试发送'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 3));
      expect(calls, 2);
      expect(loads, 2);
      expect(tester.widget<EditableText>(field).controller.text, isEmpty);
    },
  );

  testWidgets(
    'retry loads the failed page without skipping or duplicating rows',
    (tester) async {
      final pages = <int>[];
      await pump(
        tester,
        CommentsPage(
          id: 'comic',
          fetch: (p) async {
            pages.add(p.page);
            if (pages.length == 2) throw StateError('offline');
            return feed([
              comment('1'),
              if (p.page == 2) comment('2'),
            ], pages: 2);
          },
        ),
      );
      await tester.tap(find.text('加载更多'));
      await tester.pumpAndSettle();
      expect(find.text('留言内容1'), findsOneWidget);
      await tester.tap(find.text('加载失败，点此重试'));
      await tester.pumpAndSettle();
      expect(pages, [1, 2, 2]);
      expect(find.text('留言内容1'), findsOneWidget);
      expect(find.text('留言内容2'), findsOneWidget);
    },
  );

  testWidgets('a pending like is not posted twice', (tester) async {
    final pending = Completer<net.ActionResponse>();
    final calls = <String>[];
    await pump(
      tester,
      CommentList(
        title: '评论',
        noun: '评论',
        load: (p) async => (
          items: [CommentEntry.fromComment(comment('1'))],
          total: 1,
          pages: 1,
        ),
        like: (id) {
          calls.add(id);
          return pending.future;
        },
      ),
    );
    await tester.tap(find.byType(ThumbUp));
    await tester.tap(find.byType(ThumbUp));
    await tester.pump();
    expect(calls, ['uid1']);
    pending.complete(net.ActionResponse(action: 'like'));
    await tester.pumpAndSettle();
    expect(tester.widget<ThumbUp>(find.byType(ThumbUp)).likesCount, 1);
    expect(tester.widget<ThumbUp>(find.byType(ThumbUp)).isLiked, isTrue);
  });

  testWidgets('the original scrolls away and replies are posted to its id', (
    tester,
  ) async {
    final sent = <net.SendCommentPayload>[];
    await pump(
      tester,
      SubCommentsPage(
        comment: comment('8', text: '长篇原文' * 100),
        fetch: (_) async => net.SubCommentsResponse.empty,
        post: (p) async {
          sent.add(p);
        },
      ),
      size: const Size(320, 568),
      scale: 2,
    );
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -370));
    await tester.pumpAndSettle();
    expect(find.text('暂时没有回复'), findsOneWidget);
    await tester.enterText(find.byType(EditableText), '我的回复');
    await tester.pump();
    await tester.tap(find.byTooltip('发送'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 3));
    expect(sent.single.id, 'id8');
    expect(sent.single.content, '我的回复');
  });

  testWidgets(
    'landscape keyboard leaves reply input and cancel accessible at large type',
    (tester) async {
      await pump(
        tester,
        CommentsPage(id: '1', fetch: (_) async => feed([comment('7')])),
        size: const Size(844, 390),
        scale: 2,
      );
      await tester.ensureVisible(find.text('回复'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('回复'));
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 252);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText), '快捷回复');
      await tester.pump();
      expect(find.byTooltip('取消回复').hitTestable(), findsOneWidget);
      expect(find.byTooltip('发送').hitTestable(), findsOneWidget);
      expect(
        tester.getBottomRight(find.byType(EditableText)).dy,
        lessThan(138),
      );
    },
  );

  testWidgets(
    'preview opens a thread and returns directly, while nested replies keep the board',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      final preview = commentBatch(
        feed([comment('1'), comment('2'), comment('3')]),
      );
      Widget replyPage(BuildContext context, GoRouterState state) {
        final link = state.extra! as ThreadLink;
        return SubCommentsPage(
          comment: link.comment,
          onTotal: link.onTotal,
          fetch: (_) async => net.SubCommentsResponse.empty,
        );
      }

      int? total;
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => Scaffold(
              body: SafeArea(
                child: CommentPreview(
                  count: 3,
                  preview: preview,
                  onOpen: () => context.push('/comments/1'),
                  onWrite: () => context.push('/comments/1?write=1'),
                  onThread: (item) {
                    final ThreadLink link = (
                      comment: item.thread!,
                      onTotal: (n) => total = n,
                    );
                    context.push('/comment_thread', extra: link);
                  },
                ),
              ),
            ),
          ),
          ShellRoute(
            pageBuilder: buildDiscussionRoutePage,
            routes: [
              GoRoute(path: '/comment_thread', builder: replyPage),
              GoRoute(
                path: '/comments/:id',
                builder: (context, state) => CommentsPage(
                  id: '1',
                  autofocus: state.uri.queryParameters['write'] == '1',
                  fetch: (_) async => feed([comment('1')]),
                ),
                routes: [GoRoute(path: 'sub_comments', builder: replyPage)],
              ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(
          theme: AppTheme.material(Brightness.light),
          routerConfig: router,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('留言内容3'), findsNothing);
      await tester.tap(find.text('留言内容2'));
      await tester.pumpAndSettle();
      expect(total, 0);
      expect(find.text('回复详情'), findsOneWidget);
      await tester.tap(find.byTooltip('返回'));
      await tester.pumpAndSettle();
      expect(find.byType(CommentPreview), findsOneWidget);
      await tester.tap(find.text('查看全部'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2 条回复'));
      await tester.pumpAndSettle();
      expect(find.text('回复详情'), findsOneWidget);
      await tester.tap(find.byTooltip('返回'));
      await tester.pumpAndSettle();
      expect(find.text('全部评论'), findsOneWidget);
      expect(find.text('2 条回复'), findsNothing);
      await tester.tap(find.byTooltip('返回'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('写评论…'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<EditableText>(find.byType(EditableText))
            .focusNode
            .hasFocus,
        isTrue,
      );
    },
  );
}
