import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'session.dart';
import 'style.dart';

void main() => runApp(const ProviderScope(child: Portal()));
final routerProvider = Provider((ref) {
  final session = ref.watch(sessionProvider);
  final router = GoRouter(
    refreshListenable: session,
    redirect: (_, s) {
      if (!session.active) return '/login';
      if (session.mustChange) return '/password';
      if (s.uri.path == '/login' || s.uri.path == '/password') return '/';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, s) => const Login()),
      GoRoute(path: '/password', builder: (_, s) => const Login(change: true)),
      GoRoute(
        path: '/',
        builder: (_, s) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: session.logout,
              child: const Text('خروج'),
            ),
          ),
        ),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

class Portal extends ConsumerWidget {
  const Portal({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
    debugShowCheckedModeBanner: false,
    theme: receipt(),
    locale: const Locale('fa'),
    supportedLocales: const [Locale('fa')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    routerConfig: ref.watch(routerProvider),
  );
}

class Login extends ConsumerStatefulWidget {
  const Login({super.key, this.change = false});
  final bool change;
  @override
  ConsumerState<Login> createState() => _LoginState();
}

class _LoginState extends ConsumerState<Login> {
  final form = GlobalKey<FormState>();
  final values = <String, String>{};
  bool busy = false;
  String? error;
  Future<void> submit() async {
    if (busy || !form.currentState!.validate()) return;
    form.currentState!.save();
    setState(() {
      busy = true;
      error = null;
    });
    final session = ref.read(sessionProvider);
    try {
      if (widget.change) {
        await session.call(Operation.adminChangePassword, body: values);
        await session.logout();
      } else {
        await session.login(values);
      }
    } on Failure catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      values.clear();
      if (mounted) setState(() => busy = false);
    }
  }

  Widget field(String name, String label) => TextFormField(
    key: ValueKey(name),
    textDirection: TextDirection.ltr,
    enabled: !busy,
    obscureText: name.contains('password'),
    autocorrect: false,
    enableSuggestions: false,
    decoration: InputDecoration(labelText: label),
    validator: (v) {
      final s = v ?? '';
      final valid = switch (name) {
        'email' => s.trim().contains('@') && s.length <= 254,
        'totp' => RegExp(r'^[0-9]{6}$').hasMatch(s),
        _ => s.length >= (name == 'new_password' ? 12 : 1) && s.length <= 256,
      };
      return valid ? null : 'مقدار نامعتبر است';
    },
    onSaved: (v) => values[name] = name == 'email' ? v!.trim() : v!,
    onFieldSubmitted: (_) => submit(),
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xff2a2926),
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: SizedBox(
          width: 460,
          child: slip(
            Form(
              key: form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 18,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text('درگاه مدیریت هوش‌مالی', style: title),
                      ),
                      slip(
                        const Text(
                          'دسترسی اختصاصی',
                          style: TextStyle(color: teal),
                        ),
                        padding: 4,
                      ),
                    ],
                  ),
                  const Divider(color: ink),
                  if (widget.change) ...[
                    const Text(
                      'پیش از ورود، رمز یک‌بارمصرف را تغییر دهید. سپس دوباره وارد شوید.',
                    ),
                    field('current_password', 'رمز فعلی'),
                    field('new_password', 'رمز جدید (حداقل ۱۲ نویسه)'),
                  ] else ...[
                    field('email', 'پست الکترونیک سازمانی'),
                    field('password', 'کلمه عبور ادمین'),
                    field('totp', 'کد یک‌بارمصرف شش رقمی (TOTP)'),
                  ],
                  if (error != null)
                    Text(error!, style: const TextStyle(color: red)),
                  FilledButton(
                    onPressed: busy ? null : submit,
                    child: Text(
                      busy
                          ? 'لطفاً صبر کنید'
                          : widget.change
                          ? 'تغییر رمز عبور'
                          : 'تأیید هویت و ورود به مدیریت الگوها',
                    ),
                  ),
                  if (widget.change)
                    TextButton(
                      onPressed: busy ? null : ref.read(sessionProvider).logout,
                      child: const Text('خروج'),
                    ),
                  slip(
                    const Text(
                      'نشست اختصاصی مدیریت\nتغییرات الگوها و انتشار نسخه‌ها در گزارش حسابرسی ثبت می‌شود.',
                    ),
                    color: const Color(0xffebe8df),
                  ),
                  barcode(),
                ],
              ),
            ),
            padding: 32,
          ),
        ),
      ),
    ),
  );
}
