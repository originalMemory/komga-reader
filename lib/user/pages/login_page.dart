import 'package:material_ui/material_ui.dart';
import 'package:komga_reader/common/ui/ui_motion.dart';
import 'package:komga_reader/common/helper/book_agent.dart';
import 'package:komga_reader/common/platform_value.dart';
import 'package:go_router/go_router.dart';
import 'package:komga_reader/common/global_constant.dart';
import 'package:komga_reader/common/router/routes.dart';
import 'package:komga_reader/common/ui/landscape.dart';
import 'package:komga_reader/common/ui/loading_view.dart';
import 'package:komga_reader/common/ui/title_bar.dart';
import 'package:komga_reader/user/cubits/login_service.dart';

class LoginPage extends StatefulWidget {
  final String? service;
  final String? serverUrl;
  final Future<void> Function(String, String, String)? onLogin;
  const LoginPage({super.key}) : service = null, serverUrl = null, onLogin = null;

  const LoginPage.sync({
    super.key,
    required String this.service,
    required String this.serverUrl,
    required Future<void> Function(String, String, String) this.onLogin,
  });

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  late final TextEditingController _url;
  late final TextEditingController _account;
  bool _loading = false;
  bool _obscure = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    final global = GlobalConstant.instance;
    _url = TextEditingController(text: widget.serverUrl ?? global.loginInfo?.baseUrl);
    _account = TextEditingController(text: widget.onLogin == null ? global.loginInfo?.username : null);
  }

  @override
  void dispose() {
    _url.dispose();
    _account.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_loading || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final server = _url.text.trim();
      final name = _account.text.trim();
      if (widget.onLogin case final login?) {
        await login(server, name, _password.text);
        if (mounted) context.pop();
      } else {
        await LoginService.login(server, name, _password.text);
        if (mounted) context.go(Routes.home);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = widget.onLogin != null ? '登录失败，请检查服务器地址和账号密码' : e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final account = widget.onLogin != null ? '用户名' : '邮箱';
    final server = '${widget.service ?? 'Komga'} 地址';
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 426),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        LandscapeBanner(widget.service ?? 'Komga Reader', ornament: Ornament.login, subtitle: widget.onLogin != null ? '登录同步服务' : '登录你的书库'),
                        const SizedBox(height: 28),
                        TextFormField(
                          controller: _url,
                          autocorrect: false,
                          textInputAction: TextInputAction.next,
                          keyboardType: TextInputType.url,
                          decoration: InputDecoration(
                            labelText: server,
                            hintText: widget.serverUrl ?? 'http://localhost:25600',
                            prefixIcon: const Icon(Icons.dns_outlined),
                          ),
                          validator: (v) => v == null || v.trim().isEmpty ? '请输入$server' : null,
                        ),
                        const SizedBox(height: 18),
                        TextFormField(
                          controller: _account,
                          autocorrect: false,
                          textInputAction: TextInputAction.next,
                          keyboardType: widget.onLogin != null ? TextInputType.text : TextInputType.emailAddress,
                          decoration: InputDecoration(
                            labelText: account,
                            prefixIcon: Icon(widget.onLogin != null ? Icons.person_outline_rounded : Icons.mail_outline_rounded),
                          ),
                          validator: (v) => v == null || v.trim().isEmpty ? '请输入$account' : null,
                        ),
                        const SizedBox(height: 18),
                        TextFormField(
                          controller: _password,
                          obscureText: _obscure,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _login(),
                          decoration: InputDecoration(
                            labelText: '密码',
                            prefixIcon: const Icon(Icons.lock_outline_rounded),
                            suffixIcon: IconButton(
                              tooltip: _obscure ? '显示密码' : '隐藏密码',
                              icon: UiMotion.swap(
                                context,
                                _obscure,
                                Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
                              ),
                              onPressed: () => setState(() => _obscure = !_obscure),
                            ),
                          ),
                          validator: (v) => v == null || v.isEmpty ? '请输入密码' : null,
                        ),
                        if (_error != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 16),
                            child: Text(_error!, style: TextStyle(color: colors.error)),
                          ),
                        const SizedBox(height: 24),
                        FilledButton(
                          style: jadeButtonStyle(colors),
                          onPressed: _loading ? null : _login,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Opacity(opacity: _loading ? 0 : 1, child: const Text('登录')),
                              if (_loading) Positioned.fill(child: Center(child: LoadingBooks(color: colors.onSurfaceVariant))),
                            ],
                          ),
                        ),
                        if (isDesktop && widget.onLogin == null)
                          Wrap(
                            alignment: WrapAlignment.center,
                            children: [
                              TextButton.icon(
                                onPressed: _loading ? null : () => BookAgent.instance.openLocalBook(context),
                                icon: const Icon(Icons.menu_book_rounded),
                                label: const Text('打开本地图书'),
                              ),
                              TextButton.icon(
                                onPressed: _loading ? null : () => context.push(Routes.recentFiles),
                                icon: const Icon(Icons.history_rounded),
                                label: const Text('最近打开'),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (context.canPop()) TitleBar.backButton(context, () => Navigator.maybePop(context)),
          ],
        ),
      ),
    );
  }
}
