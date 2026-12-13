import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:haka_comic/network/http.dart';
import 'package:haka_comic/network/models.dart';
import 'package:haka_comic/theme/app_theme.dart';
import 'package:haka_comic/utils/common.dart' show showSnackBar;
import 'package:haka_comic/utils/log.dart';
import 'package:haka_comic/utils/request/request.dart';
import 'package:haka_comic/views/login/widgets/login_form_field.dart';
import 'package:haka_comic/views/login/widgets/login_route_button.dart';
import 'package:haka_comic/widgets/ios/ios_grouped_section.dart';
import 'package:haka_comic/widgets/ios/ios_page_scaffold.dart';
import 'package:haka_comic/widgets/toast.dart';

class Register extends StatefulWidget {
  const Register({super.key});

  @override
  State<Register> createState() => _RegisterState();
}

class _RegisterState extends State<Register> with RequestMixin {
  final _nicknameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _nicknameFocusNode = FocusNode();
  final _usernameFocusNode = FocusNode();
  final _passwordFocusNode = FocusNode();
  final _confirmPasswordFocusNode = FocusNode();
  String _genderValue = 'm';
  final targetYear = DateTime.now().year - 18;

  late final _handler = register.useRequest(
    manual: true,
    onSuccess: (data, _) {
      Log.i('Register success', '');
      Toast.show(message: '注册成功');
      context.pop();
    },
    onError: (e, _) {
      Log.e('Register error', error: e);
      showSnackBar(
        e.toString().replaceFirst("email is already exist", "用户名已存在"),
      );
    },
  );

  void submit() {
    if (_handler.state.loading) return;
    final nickname = _nicknameController.text;
    final username = _usernameController.text;
    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;
    final gender = _genderValue;
    final birthday = DateTime(targetYear, 1, 1);

    if (nickname.isEmpty ||
        username.isEmpty ||
        password.isEmpty ||
        confirmPassword.isEmpty ||
        gender.isEmpty) {
      Toast.show(message: '请填写完整信息');
      return;
    }

    if (nickname.length < 2) {
      Toast.show(message: '昵称长度至少2个字符');
      return;
    }

    if (nickname.length > 50) {
      Toast.show(message: '昵称长度不能超过50个字符');
      return;
    }

    if (!RegExp(r'^[a-zA-Z0-9]+$').hasMatch(username)) {
      Toast.show(message: '用户名只能包含字母和数字');
      return;
    }

    if (password.length < 8) {
      Toast.show(message: '密码长度至少8个字符');
      return;
    }

    if (password != confirmPassword) {
      Toast.show(message: '两次密码不一致');
      return;
    }

    _handler.run(
      RegisterPayload(
        name: nickname,
        password: password,
        email: username,
        gender: gender,
        birthday: '${birthday.year}-${birthday.month}-${birthday.day}',
      ),
    );
  }

  @override
  List<RequestHandler> registerHandler() => [_handler];

  @override
  void dispose() {
    _nicknameController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _nicknameFocusNode.dispose();
    _usernameFocusNode.dispose();
    _passwordFocusNode.dispose();
    _confirmPasswordFocusNode.dispose();
    super.dispose();
  }

  void _focus(FocusNode node) => node.requestFocus();

  void _onGenderChange(String value) {
    setState(() => _genderValue = value);
  }

  @override
  Widget build(BuildContext context) {
    return IosPageScaffold(
      title: '注册',
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    IosGroupedSection(
                      header: '账号信息',
                      footer: '用户名只能包含字母和数字',
                      dividerIndent: 92,
                      children: [
                        LoginFormField(
                          label: '昵称',
                          controller: _nicknameController,
                          focusNode: _nicknameFocusNode,
                          autofillHints: const [AutofillHints.nickname],
                          enabled: !_handler.state.loading,
                          onSubmitted: (_) => _focus(_usernameFocusNode),
                        ),
                        LoginFormField(
                          label: '用户名',
                          controller: _usernameController,
                          focusNode: _usernameFocusNode,
                          autofillHints: const [AutofillHints.newUsername],
                          enabled: !_handler.state.loading,
                          onSubmitted: (_) => _focus(_passwordFocusNode),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    IosGroupedSection(
                      header: '安全',
                      footer: '密码至少 8 个字符',
                      dividerIndent: 92,
                      children: [
                        LoginFormField(
                          label: '密码',
                          controller: _passwordController,
                          focusNode: _passwordFocusNode,
                          autofillHints: const [AutofillHints.newPassword],
                          obscureText: true,
                          enabled: !_handler.state.loading,
                          onSubmitted: (_) => _focus(_confirmPasswordFocusNode),
                        ),
                        LoginFormField(
                          label: '确认密码',
                          controller: _confirmPasswordController,
                          focusNode: _confirmPasswordFocusNode,
                          autofillHints: const [AutofillHints.newPassword],
                          obscureText: true,
                          textInputAction: TextInputAction.done,
                          enabled: !_handler.state.loading,
                          onSubmitted: (_) => submit(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    IosGroupedSection(
                      header: '性别',
                      dividerIndent: AppTheme.sectionInset,
                      children: [
                        _GenderSegmentedControl(
                          value: _genderValue,
                          enabled: !_handler.state.loading,
                          onChanged: _onGenderChange,
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    LoginRouteButton(
                      label: '注册',
                      loading: _handler.state.loading,
                      onPressed: submit,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GenderSegmentedControl extends StatelessWidget {
  const _GenderSegmentedControl({
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final String value;
  final bool enabled;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: IgnorePointer(
        ignoring: !enabled,
        child: Opacity(
          opacity: enabled ? 1 : 0.5,
          child: CupertinoSlidingSegmentedControl<String>(
            groupValue: value,
            children: const {
              'm': Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('男'),
              ),
              'f': Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('女'),
              ),
              'bot': Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('机器人'),
              ),
            },
            onValueChanged: (value) {
              if (value != null) onChanged(value);
            },
          ),
        ),
      ),
    );
  }
}
