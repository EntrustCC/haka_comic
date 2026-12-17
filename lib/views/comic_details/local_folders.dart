import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:cc_comic/database/local_favorites_helper.dart';
import 'package:cc_comic/network/models.dart';
import 'package:cc_comic/utils/extension.dart';
import 'package:cc_comic/utils/log.dart';
import 'package:cc_comic/utils/request/request.dart';
import 'package:cc_comic/widgets/error_page.dart';
import 'package:cc_comic/widgets/toast.dart';

/// 让输入框管理控制器，避免弹窗退场动画尚未结束就提前销毁控制器。
Future<String?> promptFolderName(BuildContext context) {
  var name = '';
  return showCupertinoDialog<String>(
    context: context,
    builder: (dialogContext) {
      void close([String? value]) {
        if (ModalRoute.isCurrentOf(dialogContext) == true) {
          Navigator.of(dialogContext).pop(value?.trim());
        }
      }

      return CupertinoAlertDialog(
        title: const Text('新建收藏夹'),
        content: Padding(
          padding: const EdgeInsets.only(top: 14),
          child: CupertinoTextField(
            autofocus: true,
            placeholder: '输入收藏夹名称',
            textInputAction: TextInputAction.done,
            onChanged: (value) => name = value,
            onSubmitted: close,
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => close(),
            child: const Text('取消'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => close(name),
            child: const Text('新建'),
          ),
        ],
      );
    },
  );
}

class LocalFolders extends StatefulWidget {
  const LocalFolders({super.key, required this.comic, this.scrollController});

  final Comic comic;
  final ScrollController? scrollController;

  @override
  State<LocalFolders> createState() => _LocalFoldersState();
}

class _LocalFoldersState extends State<LocalFolders> with RequestMixin {
  final _helper = LocalFavoritesHelper();

  late final _getFoldersHandler = _helper.getFoldersByComic.useRequest(
    defaultParams: widget.comic.id,
    onSuccess: (data, _) {
      Log.i('Get local folders success', data.toString());
    },
    onError: (e, _) => Log.e('Get local folders error', error: e),
  );

  late final _createFolderHandler = _helper.createFolder.useRequest(
    manual: true,
    onSuccess: (data, name) {
      if (data) {
        Log.i('Create folder success', name);
        _getFoldersHandler.refresh();
      } else {
        Toast.show(message: '「$name」已存在');
        Log.i('Create folder failed. $name already exists', name);
      }
    },
    onError: (e, name) {
      Toast.show(message: '创建失败');
      Log.e('Create folder $name error', error: e);
    },
  );

  List<LocalFolderWithFavorited> cacheFolders = [];
  late final _toggleFolderHandler = _helper.toggleComicInFolder.useRequest(
    manual: true,
    onBefore: (payload) {
      final folders = _getFoldersHandler.state.data ?? [];
      cacheFolders = folders;
      _getFoldersHandler.mutate(
        folders.map((f) {
          if (f.id != payload.folderId) return f;
          final delta = f.favorited ? -1 : 1;
          final nextCount = f.comicCount + delta;
          return LocalFolderWithFavorited(
            id: f.id,
            name: f.name,
            sortOrder: f.sortOrder,
            createdAt: f.createdAt,
            updatedAt: f.updatedAt,
            comicCount: nextCount < 0 ? 0 : nextCount,
            favorited: !f.favorited,
          );
        }).toList(),
      );
    },
    onSuccess: (_, payload) {
      Log.i(
        'Toggle comic in folder success',
        '${payload.comic.id} in ${payload.folderId}',
      );
    },
    onError: (e, _) {
      Log.e('Toggle comic in folder error', error: e);
      Toast.show(message: '操作失败');
      _getFoldersHandler.mutate(cacheFolders);
    },
  );

  @override
  List<RequestHandler> registerHandler() => [
    _getFoldersHandler,
    _createFolderHandler,
    _toggleFolderHandler,
  ];

  Future<void> _createFolder() async {
    final name = await promptFolderName(context);
    if (!mounted || name == null || name.isEmpty) return;
    _createFolderHandler.run(name);
  }

  void _retry() {
    _getFoldersHandler.refresh();
  }

  Widget _header() {
    final busy =
        _createFolderHandler.state.loading ||
        _getFoldersHandler.state.loading ||
        _toggleFolderHandler.state.loading;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          const SizedBox(width: 8),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                '收藏夹',
                style: context.textTheme.titleLarge,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: busy ? null : _retry,
            child: const Icon(CupertinoIcons.refresh, semanticLabel: '刷新'),
          ),
          CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: busy ? null : _createFolder,
            child: const Icon(CupertinoIcons.add, semanticLabel: '新建收藏夹'),
          ),
          CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: () => Navigator.of(context).maybePop(),
            child: const Icon(CupertinoIcons.xmark, semanticLabel: '关闭'),
          ),
        ],
      ),
    );
  }

  Widget _folderTile({
    required LocalFolderWithFavorited folder,
    required VoidCallback onTap,
  }) {
    final enabled =
        !_toggleFolderHandler.state.loading &&
        !_getFoldersHandler.state.loading &&
        !_createFolderHandler.state.loading;
    return CupertinoButton(
      padding: EdgeInsets.zero,
      onPressed: enabled ? onTap : null,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            spacing: 12,
            children: [
              Icon(
                CupertinoIcons.folder,
                size: 28,
                color: CupertinoTheme.of(context).primaryColor,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      folder.name,
                      style: context.textTheme.titleSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '漫画：${folder.comicCount}',
                      style: context.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Icon(
                folder.favorited
                    ? CupertinoIcons.check_mark_circled_solid
                    : CupertinoIcons.circle,
                size: 22,
                color: folder.favorited
                    ? CupertinoTheme.of(context).primaryColor
                    : CupertinoColors.tertiaryLabel.resolveFrom(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFolders(List<LocalFolderWithFavorited> folders) {
    if (folders.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          controller: widget.scrollController,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 10,
            children: [
              const Icon(CupertinoIcons.folder, size: 36),
              const Text('还没有收藏夹', textAlign: TextAlign.center),
              CupertinoButton(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                onPressed: _createFolderHandler.state.loading
                    ? null
                    : _createFolder,
                child: const Text('新建收藏夹'),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      controller: widget.scrollController,
      itemCount: folders.length,
      separatorBuilder: (context, index) => Padding(
        padding: const EdgeInsets.only(left: 56),
        child: Container(
          height: 0.5,
          color: CupertinoColors.separator.resolveFrom(context),
        ),
      ),
      itemBuilder: (context, index) {
        final folder = folders[index];
        return _folderTile(
          folder: folder,
          onTap: () {
            _toggleFolderHandler.run(
              ToggleComicInFolderPayload(
                comic: widget.comic,
                folderId: folder.id,
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Column(
        children: [
          _header(),
          Container(
            height: 0.5,
            color: CupertinoColors.separator.resolveFrom(context),
          ),
          Expanded(
            child: switch (_getFoldersHandler.state) {
              Success(:final data) => _buildFolders(data),
              Error(:final error) => SingleChildScrollView(
                child: ErrorPage(
                  errorMessage: error.toString(),
                  onRetry: _retry,
                ),
              ),
              _ => const Center(child: CupertinoActivityIndicator()),
            },
          ),
          if (_getFoldersHandler.state is Success &&
              MediaQuery.sizeOf(context).height >= 430)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              child: Text(
                '勾选可将《${widget.comic.title}》加入/移除对应收藏夹',
                style: context.textTheme.bodySmall?.copyWith(
                  color: CupertinoColors.secondaryLabel.resolveFrom(context),
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
      ),
    );
  }
}
