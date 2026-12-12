import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:haka_comic/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/utils/extension.dart';
import 'package:haka_comic/widgets/ui_avatar.dart';

class ProFile extends StatelessWidget {
  const ProFile({super.key, required this.user});

  final User user;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: Semantics(
        button: true,
        hint: '编辑个人资料',
        child: InkWell(
          onTap: () => context.push('/personal_editor'),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                UiAvatar(source: user.avatar, size: 64),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.title.copyWith(
                          fontSize: 20,
                          color: colors.onSurface,
                        ),
                      ),
                      Text(
                        '等级 ${user.level} · 经验 ${user.exp}',
                        style: AppTheme.subhead.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      if (user.slogan.trim().isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            user.slogan,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.subhead.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(CupertinoIcons.pencil, size: 22, color: colors.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
