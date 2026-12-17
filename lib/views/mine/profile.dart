import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoButton, CupertinoIcons;
import 'package:cc_comic/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:cc_comic/network/models.dart';
import 'package:cc_comic/utils/extension.dart';
import 'package:cc_comic/widgets/ui_avatar.dart';

class ProFile extends StatelessWidget {
  const ProFile({super.key, required this.user});

  final User user;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final large = MediaQuery.textScalerOf(context).scale(17) >= 24;
    final avatar = ExcludeSemantics(
      child: UiAvatar(source: user.avatar, size: 64),
    );
    final edit = ExcludeSemantics(
      child: Icon(CupertinoIcons.pencil, size: 22, color: colors.primary),
    );
    final details = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          user.name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppTheme.title.copyWith(fontSize: 21, color: colors.onSurface),
        ),
        const SizedBox(height: 3),
        Text(
          '等级 ${user.level} · 经验 ${user.exp}',
          style: AppTheme.subhead.copyWith(color: colors.onSurfaceVariant),
        ),
        if (user.slogan.trim().isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Text(
              user.slogan,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.subhead.copyWith(color: colors.onSurfaceVariant),
            ),
          ),
      ],
    );

    return Semantics(
      hint: '编辑个人资料',
      child: CupertinoButton(
        onPressed: () => context.push('/personal_editor'),
        padding: const EdgeInsets.all(18),
        borderRadius: BorderRadius.circular(20),
        color: colors.surface,
        child: large
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [avatar, const Spacer(), edit]),
                  const SizedBox(height: 12),
                  details,
                ],
              )
            : Row(
                children: [
                  avatar,
                  const SizedBox(width: 14),
                  Expanded(child: details),
                  const SizedBox(width: 8),
                  edit,
                ],
              ),
      ),
    );
  }
}
