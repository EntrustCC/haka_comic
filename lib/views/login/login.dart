import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:haka_comic/config/app_config.dart';
import 'package:haka_comic/network/http.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/utils/common.dart' show showSnackBar;
import 'package:haka_comic/utils/log.dart';
import 'package:haka_comic/utils/request/request.dart';
import 'package:haka_comic/views/login/widgets/login_form_field.dart';
import 'package:haka_comic/views/login/widgets/login_route_button.dart';
import 'package:haka_comic/widgets/ios/ios_grouped_section.dart';
import 'package:haka_comic/widgets/ios/ios_menu_button.dart';
import 'package:haka_comic/widgets/ios/ios_page_scaffold.dart';

class Login extends StatefulWidget {
  const Login({super.key});

  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> with RequestMixin {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final FocusNode _emailFocusNode = FocusNode();
  final FocusNode _passwordFocusNode = FocusNode();

  late final handler = login.useRequest(
    manual: true,
    onSuccess: (data, params) {
      Log.i('Sign in success', data.toString());
      AppConf().email = params.email;
      AppConf().password = params.password;
      AppConf().token = data.token;
      context.go('/');
    },
    onError: (e, _) {
      Log.e('Sign in failed', error: e);
      showSnackBar(e.toString());
    },
  );

  @override
  List<RequestHandler> registerHandler() => [handler];

  bool _showPassword = false;

  bool get _canSubmit =>
      !handler.state.loading &&
      _emailController.text.isNotEmpty &&
      _passwordController.text.isNotEmpty;

  void _login() {
    if (!_canSubmit) return;
    handler.run(
      LoginPayload(
        email: _emailController.text,
        password: _passwordController.text,
      ),
    );
  }

  void _focusPassword() {
    _passwordFocusNode.requestFocus();
  }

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
    _emailFocusNode.dispose();
    _passwordFocusNode.dispose();
    super.dispose();
  }

  void _openSetting(String id) {
    switch (id) {
      case 'api_settings':
        context.push('/api_settings');
      case 'proxy_settings':
        context.push('/proxy_settings');
    }
  }

  @override
  Widget build(BuildContext context) {
    final formChanges = Listenable.merge([
      _emailController,
      _passwordController,
    ]);

    return AutofillGroup(
      child: IosPageScaffold(
        body: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
          child: CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                sliver: SliverToBoxAdapter(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 430),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const _LoginHeader(),
                          const SizedBox(height: 20),
                          ListenableBuilder(
                            listenable: formChanges,
                            builder: (context, _) => _buildAction(),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        trailing: _buildSettingsMenu(),
      ),
    );
  }

  Widget _buildAction() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        IosGroupedSection(
          header: '账号密码',
          dividerIndent: 88,
          children: [_buildCredentials()],
        ),
        const SizedBox(height: 20),
        LoginRouteButton(
          onPressed: _canSubmit ? _login : null,
          loading: handler.state.loading,
          label: '登录',
        ),
        const SizedBox(height: 8),
        CupertinoButton(
          minimumSize: const Size(0, 44),
          padding: EdgeInsets.zero,
          onPressed: () => context.push('/register'),
          child: const Text('没有账号？注册', style: TextStyle(fontSize: 15)),
        ),
      ],
    );
  }

  Widget _buildCredentials() {
    return Column(
      children: [
        LoginFormField(
          label: '账号',
          controller: _emailController,
          focusNode: _emailFocusNode,
          autofillHints: const [AutofillHints.username],
          textInputAction: TextInputAction.next,
          enabled: !handler.state.loading,
          onSubmitted: (_) => _focusPassword(),
        ),
        LoginFormField(
          label: '密码',
          controller: _passwordController,
          focusNode: _passwordFocusNode,
          autofillHints: const [AutofillHints.password],
          textInputAction: TextInputAction.done,
          obscureText: !_showPassword,
          enabled: !handler.state.loading,
          onSubmitted: (_) => _login(),
          suffix: LoginPasswordSuffix(
            visible: _showPassword,
            onPressed: () => setState(() => _showPassword = !_showPassword),
          ),
        ),
      ],
    );
  }

  Widget _buildSettingsMenu() {
    return IosMenuButton(
      tooltip: '设置',
      items: const [
        IosMenuItem(id: 'api_settings', title: 'API切换', systemImage: 'network'),
        IosMenuItem(id: 'proxy_settings', title: '代理设置', systemImage: 'globe'),
      ],
      onSelected: _openSetting,
    );
  }
}

class _LoginHeader extends StatelessWidget {
  const _LoginHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: ColoredBox(
              color: CupertinoColors.white,
              child: Image.asset(
                'assets/images/foreground.png',
                width: 52,
                height: 52,
                cacheWidth: 104,
                errorBuilder: (_, _, _) => const Icon(
                  CupertinoIcons.book,
                  size: 29,
                  color: AppTheme.tint,
                ),
              ),
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'cc comic',
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.6,
                    color: CupertinoColors.label.resolveFrom(context),
                  ),
                ),
                Text(
                  '登录你的账号',
                  style: TextStyle(
                    fontSize: 14,
                    color: CupertinoColors.secondaryLabel.resolveFrom(context),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
