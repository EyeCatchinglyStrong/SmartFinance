import 'studio.dart';
import 'metrics.dart';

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
      GoRoute(path: '/', builder: (_, s) => const Studio()),
      GoRoute(path: '/metrics', builder: (_, s) => const Metrics()),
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
    decoration: InputDecoration(labelText: label, hintText: label),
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
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 760;
    final formContent = Form(
      key: form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'ح',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'حسابچی · درگاه مدیریت',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            widget.change ? 'تغییر رمز عبور' : 'ورود کارشناس',
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
          ),
          Text(
            widget.change
                ? 'برای ادامه، رمز عبور موقت خود را تغییر دهید.'
                : 'استودیو الگوهای پیامک بانکی · دسترسی کارشناسی',
            style: const TextStyle(color: muted),
          ),
          const SizedBox(height: 4),
          if (widget.change) ...[
            field('current_password', 'رمز فعلی'),
            field('new_password', 'رمز جدید (حداقل ۱۲ نویسه)'),
          ] else ...[
            field('email', 'پست الکترونیکی کارشناس'),
            field('password', 'کلمه عبور امنیتی'),
            field('totp', 'کد یک‌بارمصرف دومرحله‌ای (TOTP)'),
          ],
          if (error != null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xfffdecec),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(error!, style: const TextStyle(color: red)),
            ),
          FilledButton.icon(
            onPressed: busy ? null : submit,
            icon: Icon(widget.change ? Icons.lock_reset : Icons.lock_outline),
            label: Text(
              busy
                  ? 'لطفاً صبر کنید'
                  : widget.change
                  ? 'ثبت رمز جدید'
                  : 'تأیید هویت و ورود به پنل',
            ),
          ),
          if (widget.change)
            TextButton(
              onPressed: busy ? null : ref.read(sessionProvider).logout,
              child: const Text('خروج'),
            ),
          if (!widget.change)
            TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => AlertDialog(
                  title: Text('وضعیت‌های امنیتی ورود'),
                  content: SizedBox(
                    width: 720,
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: const [
                        _AuthStateCard(
                          icon: Icons.error_outline,
                          color: red,
                          title: 'خطای اعتبارسنجی · ۴۰۱',
                          body: 'ایمیل، رمز عبور یا کد TOTP نامعتبر است.',
                        ),
                        _AuthStateCard(
                          icon: Icons.lock_outline,
                          color: amber,
                          title: 'قفل موقت · ۴۲۳',
                          body: 'پس از ۶ تلاش ناموفق، حساب برای ۱۵ دقیقه مسدود می‌شود.',
                        ),
                        _AuthStateCard(
                          icon: Icons.speed_outlined,
                          color: Color(0xfff97316),
                          title: 'محدودیت نرخ · ۴۲۹',
                          body: 'بیش از ۲۰ درخواست در ساعت از این نشانی ثبت شده است.',
                        ),
                        _AuthStateCard(
                          icon: Icons.shield_outlined,
                          color: primary,
                          title: 'تغییر رمز الزامی',
                          body: 'پیش از دسترسی به پنل، رمز جدیدی با حداقل ۱۲ نویسه ثبت کنید.',
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              child: const Text('وضعیت‌های امنیتی ورود'),
            ),
        ],
      ),
    );
    final infoPanel = Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xff4f46e5), Color(0xff6d5bf0)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      padding: const EdgeInsets.all(48),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.verified_user_outlined,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'ایزولاسیون کامل داده‌ها',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'این درگاه صرفاً برای توسعه و اعتبارسنجی عبارات باقاعده الگوهای بانکی طراحی شده است. سیستم مدیریت هیچ‌گونه دسترسی به اطلاعات مالی، تراکنش‌ها یا حساب‌های کاربران ندارد.',
                style: TextStyle(color: Colors.white, height: 2),
              ),
            ],
          ),
        ),
      ),
    );
    return Scaffold(
      body: SafeArea(
        child: Row(
          textDirection: TextDirection.rtl,
          children: [
            if (!compact) Expanded(child: infoPanel),
            Expanded(
              flex: compact ? 1 : 1,
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(32),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 400),
                    child: formContent,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AuthStateCard extends StatelessWidget {
  const _AuthStateCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.body,
  });
  final IconData icon;
  final Color color;
  final String title, body;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 330,
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(color: color, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(body, style: const TextStyle(color: muted)),
          ],
        ),
      ),
    ),
  );
}
