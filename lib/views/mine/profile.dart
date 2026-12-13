import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/widgets/ui_image.dart';

/// 资料卡整体可点，保留编辑入口，不再重复绘制导航安全区或模糊头像背景。
class ProFile extends StatelessWidget {
  const ProFile({super.key, required this.user});

  final User user;

  @override
  Widget build(BuildContext context) {
    final avatar = user.avatar;
    final secondary = CupertinoColors.secondaryLabel.resolveFrom(context);
    return CupertinoButton(
      padding: const EdgeInsets.all(18),
      borderRadius: BorderRadius.circular(20),
      color: CupertinoColors.secondarySystemGroupedBackground.resolveFrom(
        context,
      ),
      onPressed: () => context.push('/personal_editor'),
      child: Row(
        children: [
          ExcludeSemantics(
            child: ClipOval(
              child: avatar == null
                  ? Image.asset(
                      'assets/images/default_avatar.jpg',
                      width: 64,
                      height: 64,
                      fit: BoxFit.cover,
                    )
                  : UiImage(
                      url: avatar.url,
                      cacheKey: avatar.cacheKey,
                      width: 64,
                      height: 64,
                      shape: BoxShape.circle,
                      // 控制焦点恢复后延迟获准的图片不能改变头像尺寸。
                      placeholder: const SizedBox.square(dimension: 64),
                    ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: CupertinoColors.label.resolveFrom(context),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Lv.${user.level} · 经验 ${user.exp}',
                  style: TextStyle(fontSize: 13, color: secondary),
                ),
                const SizedBox(height: 4),
                Text(
                  user.slogan.trim().isEmpty ? '查看和编辑个人资料' : user.slogan,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 14, color: secondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          const CupertinoListTileChevron(),
        ],
      ),
    );
  }
}
