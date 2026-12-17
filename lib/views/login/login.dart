import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart' show TextInput;
import 'package:go_router/go_router.dart';
import 'package:cc_comic/config/app_config.dart';
import 'package:cc_comic/network/http.dart' show login;
import 'package:cc_comic/network/models.dart'
    show LoginPayload, LoginResponse;
import 'package:cc_comic/theme/app_theme.dart';
import 'package:cc_comic/views/login/widgets/ios_credentials.dart';
import 'package:cc_comic/views/login/widgets/login_form_field.dart';
import 'package:cc_comic/views/login/widgets/login_route_button.dart';
import 'package:cc_comic/widgets/ios/ios_grouped_section.dart';
import 'package:cc_comic/widgets/ios/ios_menu_button.dart';
import 'package:cc_comic/widgets/ios/ios_page_scaffold.dart';

class Login extends StatefulWidget {
  const Login({super.key, this.signIn = login});

  final Future<LoginResponse> Function(LoginPayload) signIn;

  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  bool _submitting = false;
  String? _error;

  Future<bool> _submit(String account, String password) async {
    final name = account.trim();
    if (_submitting || name.isEmpty || password.isEmpty) return false;
    final revision = AppConf().sessionRevision;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final response = await widget.signIn(
        LoginPayload(email: name, password: password),
      );
      if (!mounted ||
          AppConf().sessionRevision != revision ||
          ModalRoute.of(context)?.isCurrent == false) {
        return false;
      }
      if (response.token.isEmpty) throw const FormatException();
      if (!Platform.isIOS) TextInput.finishAutofillContext();
      AppConf()
        ..email = name
        ..token = response.token;
      context.go('/');
      return true;
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error == '账号或密码不正确'
              ? '账号或密码不正确，请重试'
              : '登录失败，请检查账号、密码或网络连接后重试';
        });
      }
      return false;
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _openSetting(String id) {
    if (_submitting) return;
    switch (id) {
      case 'api_settings':
        context.push('/api_settings');
      case 'proxy_settings':
        context.push('/proxy_settings');
    }
  }

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    return IosPageScaffold(
      automaticallyImplyLeading: false,
      trailing: IosMenuButton(
        tooltip: '设置',
        systemImage: 'gearshape',
        icon: CupertinoIcons.gear,
        items: const [
          IosMenuItem(
            id: 'api_settings',
            title: 'API切换',
            systemImage: 'network',
          ),
          IosMenuItem(
            id: 'proxy_settings',
            title: '代理设置',
            systemImage: 'globe',
          ),
        ],
        onSelected: _openSetting,
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        // Do not compete with the UIKit fields for taps in the gesture arena.
        onTap: Platform.isIOS
            ? null
            : () => FocusManager.instance.primaryFocus?.unfocus(),
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 不切换表单子树，避免键盘弹出时重建 iOS 输入焦点。
                  Offstage(offstage: keyboard, child: const _LoginHeader()),
                  if (Platform.isIOS)
                    IosCredentials(onSubmit: _submit)
                  else
                    _CredentialsFallback(
                      submitting: _submitting,
                      onSubmit: _submit,
                    ),
                  if (_error != null)
                    Semantics(
                      liveRegion: true,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 14),
                        child: Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: CupertinoColors.systemRed.resolveFrom(
                              context,
                            ),
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  CupertinoButton(
                    minimumSize: const Size(0, 44),
                    padding: EdgeInsets.zero,
                    onPressed: _submitting
                        ? null
                        : () => context.push('/register'),
                    child: const Text(
                      '没有账号？注册',
                      style: TextStyle(fontSize: 15),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LoginHeader extends StatelessWidget {
  const _LoginHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: [
          ExcludeSemantics(
            child: ClipRSuperellipse(
              borderRadius: BorderRadius.circular(20),
              child: Image.asset(
                'assets/icons/ios/AppIcon.png',
                width: 80,
                height: 80,
                cacheWidth: (80 * MediaQuery.devicePixelRatioOf(context))
                    .ceil(),
                errorBuilder: (_, _, _) => const Icon(
                  CupertinoIcons.book,
                  size: 48,
                  color: AppTheme.tint,
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Semantics(
            header: true,
            child: Text(
              '登录 CC Comic',
              textAlign: TextAlign.center,
              style: AppTheme.largeTitle.copyWith(
                fontSize: 28,
                color: CupertinoColors.label.resolveFrom(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CredentialsFallback extends StatefulWidget {
  const _CredentialsFallback({
    required this.submitting,
    required this.onSubmit,
  });
  final bool submitting;
  final Future<bool> Function(String account, String password) onSubmit;

  @override
  State<_CredentialsFallback> createState() => _CredentialsFallbackState();
}

class _CredentialsFallbackState extends State<_CredentialsFallback> {
  final _account = TextEditingController(text: AppConf().email);
  final _password = TextEditingController();
  final _passwordFocus = FocusNode();
  bool _showPassword = false;

  @override
  void dispose() {
    _account.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _login() => widget.onSubmit(_account.text, _password.text);

  @override
  Widget build(BuildContext context) {
    return AutofillGroup(
      onDisposeAction: AutofillContextAction.cancel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          IosGroupedSection(
            cornerRadius: 20,
            dividerIndent: 88,
            children: [
              LoginFormField(
                label: '账号',
                controller: _account,
                autofillHints: const [AutofillHints.username],
                enabled: !widget.submitting,
                onSubmitted: (_) => _passwordFocus.requestFocus(),
              ),
              LoginFormField(
                label: '密码',
                controller: _password,
                focusNode: _passwordFocus,
                autofillHints: const [AutofillHints.password],
                textInputAction: TextInputAction.done,
                obscureText: !_showPassword,
                enabled: !widget.submitting,
                onSubmitted: (_) => _login(),
                suffix: LoginPasswordSuffix(
                  visible: _showPassword,
                  onPressed: () =>
                      setState(() => _showPassword = !_showPassword),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ListenableBuilder(
            listenable: Listenable.merge([_account, _password]),
            builder: (_, _) => LoginRouteButton(
              onPressed:
                  !widget.submitting &&
                      _account.text.trim().isNotEmpty &&
                      _password.text.isNotEmpty
                  ? _login
                  : null,
              loading: widget.submitting,
              label: '登录',
            ),
          ),
        ],
      ),
    );
  }
}
