import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoIcons, CupertinoNavigationBar, CupertinoSliverRefreshControl;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:cc_comic/network/http.dart';
import 'package:cc_comic/network/models.dart';
import 'package:cc_comic/theme/app_theme.dart';
import 'package:cc_comic/views/comments/comment_input.dart';
import 'package:cc_comic/views/comments/comment_list_footer.dart';
import 'package:cc_comic/views/comments/comment_tile.dart';
import 'package:cc_comic/views/comments/thumb_up.dart';
import 'package:cc_comic/widgets/ios/ios_glass_button.dart';
import 'package:cc_comic/widgets/toast.dart';

typedef CommentBatch = ({List<CommentEntry> items, int total, int pages});
typedef ThreadLink = ({Comment comment, ValueChanged<int> onTotal});

class CommentList extends StatefulWidget {
  const CommentList({
    super.key,
    required this.title,
    required this.noun,
    required this.load,
    this.threadPath,
    this.original,
    this.send,
    this.onTotal,
    this.onFirstPage,
    this.autofocus = false,
    this.reply = sendReply,
    this.like = likeComment,
  });

  final String title;
  final String noun;
  final Future<CommentBatch> Function(int page) load;
  final String? threadPath;
  final Comment? original;
  final Future<void> Function(String text)? send;
  final Future<void> Function(SendCommentPayload) reply;
  final Future<ActionResponse> Function(String) like;
  final ValueChanged<int>? onTotal;
  final ValueChanged<CommentBatch>? onFirstPage;
  final bool autofocus;

  @override
  State<CommentList> createState() => _CommentListState();
}

class _CommentListState extends State<CommentList> {
  final _scroll = ScrollController();
  final _input = GlobalKey<CommentInputState>();
  final _entries = <String, CommentEntry>{};
  final _busyLikes = <String>{};
  final _likes = <String, ({bool liked, int count})>{};
  int _page = 0;
  int _pages = 0;
  int _total = 0;
  int _request = 0;
  bool _loading = false;
  bool _editing = false;
  int? _failedPage;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_nearEnd);
    _fetch(1);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _nearEnd() {
    final p = _scroll.position;
    if (!_loading &&
        _failedPage == null &&
        _page < _pages &&
        p.maxScrollExtent > 0 &&
        p.extentAfter < 160 &&
        p.pixels > 0) {
      _fetch(_page + 1);
    }
  }

  Future<void> _fetch(int page) async {
    if (page != 1 && (_loading || page != _page + 1)) return;
    final request = ++_request;
    setState(() {
      _loading = true;
      _failedPage = null;
    });
    try {
      final result = await widget.load(page);
      if (!mounted || _request != request) return;
      setState(() {
        if (page == 1) {
          _entries.clear();
          _likes.removeWhere((id, _) => !_busyLikes.contains(id));
        }
        for (final item in result.items) {
          _entries[item.id] = item;
        }
        _total = result.total;
        _pages = result.pages;
        _page = page;
        _loading = false;
      });
      widget.onTotal?.call(_total);
      if (page == 1) widget.onFirstPage?.call(result);
    } catch (_) {
      if (!mounted || _request != request) return;
      setState(() {
        _failedPage = page;
        _loading = false;
      });
    }
  }

  Future<void> _like(CommentEntry entry) async {
    final id = entry.id;
    if (!_busyLikes.add(id)) return;
    final before = _likes[id]?.liked ?? entry.liked;
    final count = _likes[id]?.count ?? entry.likes;
    setState(() {});
    try {
      final result = await widget.like(id);
      if (!mounted) return;
      final liked = switch (result.action) {
        'like' => true,
        'unlike' => false,
        _ => !before,
      };
      final next =
          count +
          (liked == before
              ? 0
              : liked
              ? 1
              : -1);
      _likes[id] = (liked: liked, count: next < 0 ? 0 : next);
    } catch (_) {
      if (mounted) Toast.show(message: '点赞失败，请重试');
    } finally {
      if (mounted) setState(() => _busyLikes.remove(id));
    }
  }

  void _setReplyCount(Comment comment, int count) {
    if (!mounted) return;
    final previous = _entries[comment.uid];
    if (previous == null || previous.replies == count) return;
    setState(() {
      _entries[comment.uid] = CommentEntry.fromComment(
        comment,
        comic: previous.comic,
        game: previous.game,
        replyCount: count,
      );
    });
    widget.onFirstPage?.call((
      items: _entries.values.take(2).toList(),
      total: _total,
      pages: _pages,
    ));
  }

  void _sent(Comment? target) {
    if (target != null) {
      final count =
          _entries[target.uid]?.replies ??
          target.totalComments ??
          target.commentsCount;
      _setReplyCount(target, count + 1);
      Toast.show(message: '已回复');
      return;
    }
    Toast.show(message: '${widget.noun}已发送');
    if (_scroll.hasClients) _scroll.jumpTo(0);
    _fetch(1);
  }

  void _open(Comment comment) {
    FocusScope.of(context).unfocus();
    final ThreadLink link = (
      comment: comment,
      onTotal: (count) {
        _setReplyCount(comment, count);
      },
    );
    context.push(widget.threadPath!, extra: link);
  }

  Widget _row(CommentEntry item) {
    final thread = item.thread;
    final like = _likes[item.id];
    return CommentTile(
      key: ValueKey(item.id),
      item: item,
      onThread: thread != null && widget.threadPath != null
          ? () => _open(thread)
          : null,
      onReply: thread != null && widget.send != null
          ? () => _input.currentState?.replyTo(thread)
          : null,
      likeButton: ThumbUp(
        isLiked: like?.liked ?? item.liked,
        likesCount: like?.count ?? item.likes,
        busy: _busyLikes.contains(item.id),
        onTap: () => _like(item),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final items = _entries.values.toList(growable: false);
    final original = widget.original;
    final noun = widget.noun;
    final firstFailed = _failedPage == 1 && _page > 0;
    final footer = CommentListFooter(
      loading: _loading,
      failed: _failedPage != null,
      empty: items.isEmpty,
      more: _page < _pages,
      noun: noun,
      onLoad: () => _fetch(_failedPage ?? _page + 1),
      onWrite: widget.send != null && !_editing
          ? () => _input.currentState?.replyTo(null)
          : null,
    );
    return Scaffold(
      backgroundColor: colors.surface,
      appBar: CupertinoNavigationBar(
        transitionBetweenRoutes: false,
        automaticallyImplyLeading: false,
        backgroundColor: colors.surface,
        border: null,
        leading: _DiscussionAction(
          label: '返回',
          symbol: 'chevron.backward',
          icon: CupertinoIcons.back,
          onPressed: () => Navigator.of(
            context,
            rootNavigator: !Navigator.of(context).canPop(),
          ).maybePop(),
        ),
        middle: Text(
          widget.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: _editing
            ? _DiscussionAction(
                label: '收起键盘',
                symbol: 'keyboard.chevron.compact.down',
                icon: CupertinoIcons.keyboard_chevron_compact_down,
                onPressed: () => _input.currentState?.dismissKeyboard(),
              )
            : null,
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, box) => Column(
            children: [
              Expanded(
                child: CustomScrollView(
                  controller: _scroll,
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  slivers: [
                    CupertinoSliverRefreshControl(onRefresh: () => _fetch(1)),
                    if (original != null)
                      SliverToBoxAdapter(
                        child: CommentTile(
                          item: CommentEntry.fromComment(original),
                          original: true,
                          onReply: () => _input.currentState?.replyTo(null),
                        ),
                      ),
                    if (items.isNotEmpty)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(18, 14, 16, 4),
                          child: Row(
                            children: [
                              Flexible(
                                child: Semantics(
                                  header: true,
                                  child: Text('全部$noun', style: AppTheme.title),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  '$_total',
                                  style: AppTheme.rowTitle.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (firstFailed)
                      SliverToBoxAdapter(
                        child: TextButton(
                          onPressed: () => _fetch(1),
                          child: const Text('刷新失败，点此重试'),
                        ),
                      ),
                    SliverList.separated(
                      itemCount: items.length,
                      separatorBuilder: (_, _) => Divider(
                        height: 1,
                        indent: 68,
                        endIndent: 16,
                        color: colors.outlineVariant,
                      ),
                      itemBuilder: (_, i) => _row(items[i]),
                    ),
                    if (!firstFailed)
                      if (original == null && items.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(child: footer),
                        )
                      else
                        SliverToBoxAdapter(child: footer),
                  ],
                ),
              ),
              if (widget.send != null)
                Focus(
                  canRequestFocus: false,
                  onFocusChange: (editing) {
                    if (mounted && editing != _editing) {
                      setState(() => _editing = editing);
                    }
                  },
                  child: CommentInput(
                    key: _input,
                    availableHeight: box.maxHeight,
                    placeholder: original == null
                        ? '写$noun…'
                        : '回复 ${original.user.name}…',
                    autofocus: widget.autofocus,
                    send: widget.send!,
                    reply: widget.reply,
                    onSent: _sent,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Native views stay in the navigation bar, never in scrolling comment cells.
class _DiscussionAction extends StatelessWidget {
  const _DiscussionAction({
    required this.label,
    required this.symbol,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final String symbol;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 44,
    child: Platform.isIOS
        ? IosGlassButton(
            label: label,
            systemImage: symbol,
            iconOnly: true,
            onPressed: onPressed,
          )
        : IconButton(
            tooltip: label,
            icon: Icon(icon, size: 22),
            color: Theme.of(context).colorScheme.primary,
            onPressed: onPressed,
          ),
  );
}
