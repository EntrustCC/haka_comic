import 'package:cupertino_ui/cupertino_ui.dart';

import 'dart:ui' show BoxHeightStyle, BoxWidthStyle;

import 'package:haka_comic/theme/app_theme.dart';

/// 分组表单的行内输入框，保留 44pt 触控高度与系统明暗配色。
class LoginFormField extends StatelessWidget {
  const LoginFormField({
    super.key,
    required this.label,
    required this.controller,
    this.focusNode,
    this.autofillHints,
    this.textInputAction = TextInputAction.next,
    this.onSubmitted,
    this.obscureText = false,
    this.enabled = true,
    this.suffix,
  });

  final String label;
  final TextEditingController controller;
  final FocusNode? focusNode;
  final Iterable<String>? autofillHints;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onSubmitted;
  final bool obscureText;
  final bool enabled;
  final Widget? suffix;

  @override
  Widget build(BuildContext context) {
    final fieldStyle = TextStyle(
      fontSize: 16,
      color: CupertinoColors.label.resolveFrom(context),
    );
    final passwordStyle = fieldStyle.copyWith(fontSize: 18, letterSpacing: 1);

    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) => Semantics(
        label: label,
        textField: true,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppTheme.rowHeight),
          child: Padding(
            padding: const EdgeInsets.only(
              left: AppTheme.sectionInset,
              right: 8,
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 76,
                  child: ExcludeSemantics(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: fieldStyle,
                    ),
                  ),
                ),
                Expanded(
                  child: CupertinoTextField(
                    controller: controller,
                    focusNode: focusNode,
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: CupertinoColors.separator.resolveFrom(context),
                          width: AppTheme.hairline,
                        ),
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    placeholder: '请输入$label',
                    placeholderStyle: fieldStyle.copyWith(
                      color: CupertinoColors.placeholderText.resolveFrom(
                        context,
                      ),
                    ),
                    style: obscureText ? passwordStyle : fieldStyle,
                    selectionHeightStyle: BoxHeightStyle.strut,
                    selectionWidthStyle: BoxWidthStyle.tight,
                    cursorColor: CupertinoTheme.of(context).primaryColor,
                    keyboardAppearance: CupertinoTheme.brightnessOf(context),
                    autofillHints: autofillHints,
                    textInputAction: textInputAction,
                    onSubmitted: onSubmitted,
                    obscureText: obscureText,
                    autocorrect: false,
                    enableSuggestions: !obscureText,
                    enabled: enabled,
                    // 只有可显示的明文输入提供清除按钮。
                    clearButtonMode:
                        suffix == null && !obscureText && value.text.isNotEmpty
                        ? OverlayVisibilityMode.editing
                        : OverlayVisibilityMode.never,
                    suffix: suffix,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 密码显示按钮使用 44pt 命中区，朗读内容随显示状态更新。
class LoginPasswordSuffix extends StatelessWidget {
  const LoginPasswordSuffix({
    super.key,
    required this.visible,
    required this.onPressed,
  });

  final bool visible;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: const Size(44, 44),
      onPressed: onPressed,
      child: Icon(
        visible ? CupertinoIcons.eye_slash : CupertinoIcons.eye,
        size: 21,
        color: CupertinoColors.secondaryLabel.resolveFrom(context),
        semanticLabel: visible ? '隐藏密码' : '显示密码',
      ),
    );
  }
}
