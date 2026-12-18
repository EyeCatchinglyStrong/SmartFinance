import 'package:flutter/material.dart';

import '../../../core/theme/calm_components.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../data/local/repositories/settings_repository.dart';

/// Consent toggle for anonymous template skeleton uploads (018 T032, c07 row).
///
/// Defaults to `false` (off). Only when enabled does the daily upload job
/// send scrubbed, digit-free format skeletons to `POST /v1/catalog/skeletons`.
class SkeletonConsentTile extends StatefulWidget {
  const SkeletonConsentTile({
    super.key,
    this.settings,
    this.initialValue = false,
    this.onChanged,
  });

  final SettingsRepository? settings;
  final bool initialValue;
  final ValueChanged<bool>? onChanged;

  @override
  State<SkeletonConsentTile> createState() => _SkeletonConsentTileState();
}

class _SkeletonConsentTileState extends State<SkeletonConsentTile> {
  late bool _enabled = widget.initialValue;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final settings = widget.settings;
    if (settings == null) return;
    final val = await settings.skeletonUploadConsent();
    if (!mounted) return;
    setState(() {
      _enabled = val;
      _loaded = true;
    });
  }

  Future<void> _toggle(bool value) async {
    setState(() {
      _enabled = value;
      _loaded = true;
    });
    final settings = widget.settings;
    if (settings != null) {
      await settings.setSkeletonUploadConsent(value);
    }
    widget.onChanged?.call(value);
  }

  @override
  Widget build(BuildContext context) {
    final active = _loaded ? _enabled : widget.initialValue;
    return CalmCard(
      radius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'کمک به بهبود شناسایی پیامک‌ها',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: CalmTokens.ink,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'ارسال الگوی بدون عدد و بدون نام برای پیامک‌های ناشناس (حداکثر ۲۰ مورد در روز)',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: CalmTokens.muted,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Switch(
            value: active,
            onChanged: _toggle,
          ),
        ],
      ),
    );
  }
}
