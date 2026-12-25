import 'package:flutter/material.dart';

import 'session.dart';
import 'style.dart';

class Publish extends StatefulWidget {
  const Publish({
    super.key,
    required this.api,
    required this.id,
    required this.version,
    required this.count,
  });
  final Session api;
  final String id;
  final int version, count;
  @override
  State<Publish> createState() => _PublishState();
}

class _PublishState extends State<Publish> {
  final code = TextEditingController();
  bool busy = false;
  Json? result;
  String? error;
  @override
  void dispose() {
    code.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    setState(() {
      busy = true;
      error = null;
    });
    final otp = code.text;
    code.clear();
    try {
      result = await widget.api.call(
        Operation.adminPublishBundle,
        body: {
          'draft_ids': [widget.id],
          'totp': otp,
          'expected_active_version': widget.version,
        },
      );
    } on Failure catch (e) {
      error = e.status == 401 ? 'کد تأیید نامعتبر است.' : e.message;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: slip(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 18,
              children: [
                const Icon(
                  Icons.verified_user_outlined,
                  size: 44,
                  color: primary,
                ),
                const Text(
                  'تأیید انتشار نسخه جدید بسته الگوها',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  textAlign: TextAlign.center,
                ),
                const Text(
                  'نیازمند مجوز catalog_publisher و کد TOTP',
                  style: TextStyle(color: muted),
                  textAlign: TextAlign.center,
                ),
                if (result != null)
                  SelectableText(
                    "نسخه ${result!['version']} منتشر شد\n${result!['key_id']} • ${result!['sha256']}",
                  )
                else ...[
                  slip(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text("نسخه فعلی: v${widget.version}"),
                        Text("نسخه پیشنهادی: v${widget.version + 1} (Ed25519)"),
                        Text(
                          "تست‌های موفق: ${widget.count}",
                          style: const TextStyle(color: green),
                        ),
                      ],
                    ),
                  ),
                  const Text(
                    'انتشار به مجوز catalog_publisher و کد تازه نیاز دارد.',
                  ),
                  TextField(
                    controller: code,
                    enabled: !busy,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    autocorrect: false,
                    enableSuggestions: false,
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.ltr,
                    style: mono.copyWith(letterSpacing: 6),
                    decoration: InputDecoration(
                      labelText: 'کد تأیید انتشار (TOTP)',
                      errorText: error,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  FilledButton.icon(
                    onPressed:
                        !busy && RegExp(r'^[0-9]{6}$').hasMatch(code.text)
                        ? submit
                        : null,
                    icon: const Icon(Icons.upload_outlined),
                    label: Text("امضا و انتشار نسخه v${widget.version + 1}"),
                  ),
                ],
                TextButton(
                  onPressed: busy
                      ? null
                      : () => Navigator.pop(context, result != null),
                  child: Text(result == null ? 'انصراف' : 'بازگشت به استودیو'),
                ),
                barcode(),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
