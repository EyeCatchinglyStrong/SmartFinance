import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/format/money.dart';
import '../../core/theme/receipt_tokens.dart';
import '../../data/remote/core_api_client.dart';

/// Explicit allowlist for the shared slip. Never serialize the space DTO:
/// it also includes invite credentials, internal IDs and membership metadata.
class SettlementSummary {
  const SettlementSummary._(
    this.lines,
    this.direction,
    this.shareLabel,
    this.errorLabel,
  );

  final List<String> lines;
  final TextDirection direction;
  final String shareLabel;
  final String errorLabel;
  String get text => lines.join('\n');

  static Future<SettlementSummary> load(
    SpaceDetailDto space,
    SettlementPlanDto plan,
    Locale locale,
  ) async {
    if (space.currency != 'IRR') throw const FormatException('Expected IRR');
    final en = locale.languageCode == 'en';
    final lang = en ? 'en' : 'fa';
    final source = await rootBundle.loadString('lib/core/l10n/app_$lang.arb');
    final messages = jsonDecode(source) as Map<String, dynamic>;
    String template(String key, [Map<String, String> values = const {}]) =>
        (messages[key] as String).replaceAllMapped(
          RegExp(r'\{(\w+)\}'),
          (m) => values[m[1]]!,
        );
    String amount(int rials) {
      if (!en) return formatMoney(rials, mode: CurrencyMode.rial);
      final digits = rials.toString().replaceAllMapped(
        RegExp(r'\B(?=(\d{3})+(?!\d))'),
        (_) => ',',
      );
      return '$digits IRR';
    }

    // A nickname must not inject extra transfer rows or override text direction.
    String label(String value) => value
        .replaceAll(RegExp(r'[\r\n\u2028-\u202e\u2066-\u2069]'), ' ')
        .trim();
    final names = {
      for (final member in space.members) member.id: label(member.nickname),
    };
    String member(String id) {
      final name = names[id];
      if (name == null || name.isEmpty) {
        throw const FormatException('Unknown settlement member');
      }
      return name;
    }

    final rows = [
      template('settlementTitle', {'space': label(space.name)}),
      template('settlementTotal', {'amount': amount(space.totalSpentMinor)}),
      template(plan.transfers.isEmpty ? 'settlementEmpty' : 'settlementPlan'),
      for (final row in plan.transfers)
        template('settlementTransfer', {
          'payer': member(row.fromMemberId),
          'receiver': member(row.toMemberId),
          'amount': amount(row.amountMinor),
        }),
    ];
    return SettlementSummary._(
      List.unmodifiable(rows),
      en ? TextDirection.ltr : TextDirection.rtl,
      template('settlementShare'),
      template('settlementError'),
    );
  }
}

/// Capture only the payment rows and totals, excluding the share control.
Future<ShareResult> shareSettlement(
  SettlementSummary summary,
  GlobalKey boundaryKey, {
  Future<Directory> Function() temporaryDirectory = getTemporaryDirectory,
  Future<ShareResult> Function(ShareParams)? send,
}) async {
  final boundary = boundaryKey.currentContext?.findRenderObject();
  if (boundary is! RenderRepaintBoundary ||
      !boundary.attached ||
      !boundary.hasSize) {
    throw StateError('Settlement slip is not mounted');
  }
  final image = await boundary.toImage(pixelRatio: 2);
  final ByteData? png;
  try {
    png = await image.toByteData(format: ui.ImageByteFormat.png);
  } finally {
    image.dispose();
  }
  if (png == null) throw StateError('Could not encode settlement slip');
  final directory = await (await temporaryDirectory()).createTemp(
    'settlement-',
  );
  final file = File('${directory.path}/receipt.png');
  try {
    await file.writeAsBytes(
      png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes),
      flush: true,
    );
    final params = ShareParams(
      text: summary.text,
      files: [XFile(file.path, mimeType: 'image/png')],
    );
    return await (send ?? SharePlus.instance.share)(params);
  } finally {
    if (await file.exists()) await file.delete();
    await directory.delete();
  }
}

/// Embed the complete, non-scrolling slip inside S12's scroll view.
class SettlementSlip extends StatefulWidget {
  const SettlementSlip({super.key, required this.summary, this.boundaryKey});
  final SettlementSummary summary;
  final GlobalKey? boundaryKey;

  @override
  State<SettlementSlip> createState() => _SettlementSlipState();
}

class _SettlementSlipState extends State<SettlementSlip> {
  final _key = GlobalKey();
  bool _busy = false;

  Future<void> _share() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await shareSettlement(widget.summary, widget.boundaryKey ?? _key);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(widget.summary.errorLabel)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final summary = widget.summary;
    return Directionality(
      textDirection: summary.direction,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          RepaintBoundary(
            key: widget.boundaryKey ?? _key,
            child: Container(
              color: ReceiptTokens.paper,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (index, line) in summary.lines.indexed) ...[
                    if (index == 2)
                      const Divider(color: ReceiptTokens.ink, height: 24),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Text(
                        line,
                        style: TextStyle(
                          color: ReceiptTokens.ink,
                          fontSize: index == 0 ? 18 : 14,
                          fontWeight: index == 0 || index == 2
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          OutlinedButton.icon(
            onPressed: _busy ? null : _share,
            icon: const Icon(Icons.share_outlined),
            label: Text(summary.shareLabel),
          ),
        ],
      ),
    );
  }
}
