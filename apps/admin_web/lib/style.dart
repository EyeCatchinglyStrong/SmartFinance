import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

const ink = Color(0xff111827),
    paper = Color(0xfff4f5fa),
    green = Color(0xff16a34a),
    teal = Color(0xff0e9aa7),
    red = Color(0xffe5484d),
    primary = Color(0xff4f46e5),
    muted = Color(0xff6b7280),
    line = Color(0xffedeef4),
    amber = Color(0xfff59e0b);

const mono = TextStyle(fontFamily: 'Mono', fontSize: 13);
const title = TextStyle(fontSize: 20, fontWeight: FontWeight.w700);

ThemeData receipt() => ThemeData(
  useMaterial3: true,
  fontFamily: 'Receipt',
  scaffoldBackgroundColor: paper,
  colorScheme: ColorScheme.fromSeed(
    seedColor: primary,
    primary: primary,
    surface: Colors.white,
    error: red,
  ),
  textTheme: const TextTheme(
    bodyMedium: TextStyle(color: ink, fontSize: 13),
    bodySmall: TextStyle(color: muted, fontSize: 12),
    titleLarge: TextStyle(color: ink, fontWeight: FontWeight.w700),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: const Color(0xfff6f7fb),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: line),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: primary, width: 2),
    ),
  ),
  cardTheme: CardThemeData(
    color: Colors.white,
    elevation: 1,
    shadowColor: const Color(0x0d101828),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: primary,
      foregroundColor: Colors.white,
      shape: const StadiumBorder(),
      minimumSize: const Size(100, 46),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      backgroundColor: Colors.white,
      foregroundColor: ink,
      side: BorderSide.none,
      shape: const StadiumBorder(),
      minimumSize: const Size(100, 42),
    ),
  ),
);

Widget slip(Widget child, {Color color = Colors.white, double padding = 16}) =>
    Container(
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0d101828),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Material(color: Colors.transparent, child: child),
    );

Widget barcode() => const SizedBox.shrink();

class AdminFrame extends StatelessWidget {
  const AdminFrame({super.key, required this.child, required this.active});
  final Widget child;
  final String active;

  @override
  Widget build(BuildContext context) => Row(
    textDirection: TextDirection.rtl,
    children: [
      Material(
        color: Colors.white,
        child: SizedBox(
          width: 258,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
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
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      'حسابچی',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(4, 8, 4, 24),
                  child: Text(
                    'درگاه مدیریت · بدون دسترسی به داده کاربران',
                    style: TextStyle(color: Color(0xff9ca3af), fontSize: 11),
                  ),
                ),
                _nav(context, '/', 'استودیو الگوها', Icons.code_rounded),
                _nav(context, '/editor', 'ویرایشگر الگو', Icons.edit_outlined),
                _nav(
                  context,
                  '/metrics',
                  'متریک‌ها',
                  Icons.monitor_heart_outlined,
                ),
                _nav(
                  context,
                  '/publish',
                  'انتشار نسخه',
                  Icons.file_upload_outlined,
                ),
                const Spacer(),
                const Divider(color: line),
                const ListTile(
                  contentPadding: EdgeInsets.symmetric(horizontal: 4),
                  leading: CircleAvatar(
                    backgroundColor: Color(0xffeef0ff),
                    child: Text(
                      'SM',
                      style: TextStyle(
                        color: primary,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  title: Text(
                    'کارشناس الگو',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
                  ),
                  subtitle: Text(
                    'catalog_publisher',
                    style: TextStyle(fontSize: 11, color: muted),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      Expanded(
        child: Container(color: paper, child: child),
      ),
    ],
  );

  Widget _nav(BuildContext context, String route, String label, IconData icon) {
    final selected = active == route;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        selected: selected,
        selectedTileColor: const Color(0xffeef0ff),
        iconColor: selected ? primary : muted,
        textColor: selected ? primary : muted,
        leading: Icon(icon),
        title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        onTap: () =>
            context.go(route == '/editor' || route == '/publish' ? '/' : route),
      ),
    );
  }
}
