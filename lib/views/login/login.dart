import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:haka_comic/config/app_config.dart';
import 'package:haka_comic/network/http.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/utils/common.dart';
import 'package:haka_comic/utils/log.dart';
import 'package:haka_comic/utils/request/request.dart';
import 'package:haka_comic/widgets/button.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/widgets/ios/ios_grouped_section.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:haka_comic/utils/extension.dart';

class Login extends StatefulWidget {
  const Login({super.key});

  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> with RequestMixin {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final FocusNode _passwordFocusNode = FocusNode();

  late final handler = login.useRequest(
    manual: true,
    onSuccess: (data, params) {
      if (!mounted) return;
      AppConf().email = params.email;
      AppConf().password = params.password;
      AppConf().token = data.token;
      context.go('/');
    },
    onError: (e, _) {
      Log.e('Sign in failed', error: e);
      if (mounted) showSnackBar(e.toString());
    },
  );

  @override
  List<RequestHandler> registerHandler() => [handler];

  bool _showPassword = false;

  void _login() {
    if (handler.state.loading ||
        _emailController.text.trim().isEmpty ||
        _passwordController.text.isEmpty) {
      return;
    }
    FocusScope.of(context).unfocus();
    handler.run(
      LoginPayload(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      ),
    );
  }

  void _update(_) => setState(() {});

  @override
  void initState() {
    super.initState();
    _emailController.text = AppConf().email;
    _passwordController.text = AppConf().password;
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _passwordFocusNode.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(20, 56, 20, 24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Column(
                    children: [
                      Image.asset(
                        'assets/images/foreground.png',
                        width: 106,
                        excludeFromSemantics: true,
                      ),
                      const SizedBox(height: 12),
                      Semantics(
                        header: true,
                        child: Text(
                          'cc Comic',
                          style: AppTheme.largeTitle.copyWith(
                            color: context.colorScheme.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(height: 32),
                      _buildLoginForm(),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.only(top: 8, right: 8),
                child: _buildSettingsMenu(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsMenu() {
    return MenuAnchor(
      builder: (context, controller, child) {
        return IconButton(
          tooltip: '设置',
          icon: const Icon(Icons.more_horiz),
          onPressed: () {
            if (controller.isOpen) {
              controller.close();
            } else {
              controller.open();
            }
          },
        );
      },
      menuChildren: [
        MenuItemButton(
          style: MenuItemButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 16),
          ),
          onPressed: () => context.push('/api_settings'),
          child: const Text('API切换'),
        ),
        MenuItemButton(
          style: MenuItemButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 16),
          ),
          onPressed: () => context.push('/proxy_settings'),
          child: const Text('代理设置'),
        ),
      ],
    );
  }

  Widget _buildLoginForm() {
    final password = _passwordController.text;
    final email = _emailController.text;
    final enable = password.isNotEmpty && email.trim().isNotEmpty;
    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          IosGroupedSection(
            dividerIndent: 48,
            children: [
              TextFormField(
                controller: _emailController,
                autocorrect: false,
                enableSuggestions: false,
                autofillHints: const [AutofillHints.username],
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: '账号',
                  border: InputBorder.none,
                  prefixIcon: Icon(CupertinoIcons.person, size: 21),
                ),
                onChanged: _update,
                onFieldSubmitted: (_) => _passwordFocusNode.requestFocus(),
              ),
              TextFormField(
                controller: _passwordController,
                obscureText: !_showPassword,
                focusNode: _passwordFocusNode,
                autocorrect: false,
                enableSuggestions: false,
                autofillHints: const [AutofillHints.password],
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  labelText: '密码',
                  border: InputBorder.none,
                  prefixIcon: const Icon(CupertinoIcons.lock, size: 21),
                  suffixIcon: password.isEmpty
                      ? null
                      : IconButton(
                          tooltip: _showPassword ? '隐藏密码' : '显示密码',
                          onPressed: () =>
                              setState(() => _showPassword = !_showPassword),
                          icon: Icon(
                            _showPassword
                                ? CupertinoIcons.eye_slash
                                : CupertinoIcons.eye,
                          ),
                        ),
                ),
                onChanged: _update,
                onFieldSubmitted: (_) => _login(),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Button.filled(
            onPressed: enable ? _login : null,
            isLoading: handler.state.loading,
            child: const Text('登录'),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => context.push('/register'),
            child: const Text('注册新账号'),
          ),
        ],
      ),
    );
  }
}
