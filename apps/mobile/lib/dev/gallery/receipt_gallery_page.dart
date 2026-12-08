import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/receipt_tokens.dart';
import '../../ui/receipt/receipt.dart';
import 'receipt_gallery_scenarios.dart';

/// Isolated debug/staging component gallery for the Receipt UI Kit (004).
///
/// Only registered in the router when `SF_GALLERY=true`. Scale (`1.0×` / `1.3×`)
/// and currency (`ریال` / `تومان`) controls are scoped solely to the preview
/// subtree so the gallery chrome and application-wide settings stay isolated.
class ReceiptGalleryPage extends StatefulWidget {
  const ReceiptGalleryPage({super.key});

  @override
  State<ReceiptGalleryPage> createState() => _ReceiptGalleryPageState();
}

class _ReceiptGalleryPageState extends State<ReceiptGalleryPage> {
  final MemoryCurrencySettings _previewCurrencySettings =
      MemoryCurrencySettings(CurrencyMode.rial);
  final ScrollController _scrollController = ScrollController();
  double _previewScale = 1.0;
  CurrencyMode _previewCurrencyMode = CurrencyMode.rial;
  ReceiptGalleryGroup? _selectedGroup;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _selectGroup(ReceiptGalleryGroup? next) {
    setState(() => _selectedGroup = next);
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = buildGalleryItems(_selectedGroup);

    return Scaffold(
      backgroundColor: ReceiptTokens.desk,
      appBar: ReceiptTopBar(
        title: 'گالری اجزای رسید',
        subtitle: 'کاتالوگ کیت رابط کاربری (004) · داده آزمایشی',
        leading: context.canPop()
            ? ReceiptIconButton(
                icon: Icons.arrow_back,
                semanticLabel: 'بازگشت',
                onPressed: () => context.pop(),
              )
            : null,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _GalleryControlBar(
            key: const ValueKey('gallery-controls'),
            previewScale: _previewScale,
            previewCurrencyMode: _previewCurrencyMode,
            selectedGroup: _selectedGroup,
            onScaleChanged: (next) => setState(() => _previewScale = next),
            onCurrencyModeChanged: (next) =>
                setState(() => _previewCurrencyMode = next),
            onGroupSelected: _selectGroup,
          ),
          Expanded(
            child: ProviderScope(
              overrides: [
                currencySettingsProvider.overrideWithValue(
                  _previewCurrencySettings,
                ),
                currencyModeProvider.overrideWith(
                  _GalleryCurrencyModeController.new,
                ),
              ],
              child: _PreviewCurrencySync(
                mode: _previewCurrencyMode,
                child: Builder(
                  builder: (previewContext) => MediaQuery(
                    data: MediaQuery.of(previewContext).copyWith(
                      textScaler: TextScaler.linear(_previewScale),
                    ),
                    child: DeskBackground(
                      key: const ValueKey('gallery-preview'),
                      child: ListView.separated(
                        key: const ValueKey('gallery-preview-list'),
                        controller: _scrollController,
                        padding: ReceiptTokens.slipPadding,
                        itemCount: items.length,
                        separatorBuilder: (context, index) => const SizedBox(
                          height: ReceiptTokens.containerSectionGap,
                        ),
                        itemBuilder: (context, index) => items[index],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GalleryCurrencyModeController extends CurrencyModeController {}

class _PreviewCurrencySync extends ConsumerStatefulWidget {
  const _PreviewCurrencySync({
    required this.mode,
    required this.child,
  });

  final CurrencyMode mode;
  final Widget child;

  @override
  ConsumerState<_PreviewCurrencySync> createState() =>
      _PreviewCurrencySyncState();
}

class _PreviewCurrencySyncState extends ConsumerState<_PreviewCurrencySync> {
  @override
  void initState() {
    super.initState();
    unawaited(
      Future<void>.microtask(() {
        if (mounted) {
          return ref.read(currencyModeProvider.notifier).setMode(widget.mode);
        }
      }),
    );
  }

  @override
  void didUpdateWidget(covariant _PreviewCurrencySync oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mode != widget.mode) {
      unawaited(ref.read(currencyModeProvider.notifier).setMode(widget.mode));
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _GalleryControlBar extends StatelessWidget {
  const _GalleryControlBar({
    super.key,
    required this.previewScale,
    required this.previewCurrencyMode,
    required this.selectedGroup,
    required this.onScaleChanged,
    required this.onCurrencyModeChanged,
    required this.onGroupSelected,
  });

  final double previewScale;
  final CurrencyMode previewCurrencyMode;
  final ReceiptGalleryGroup? selectedGroup;
  final ValueChanged<double> onScaleChanged;
  final ValueChanged<CurrencyMode> onCurrencyModeChanged;
  final ValueChanged<ReceiptGalleryGroup?> onGroupSelected;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: ReceiptTokens.containerSectionGap,
      vertical: ReceiptTokens.containerGap,
    ),
    decoration: const BoxDecoration(
      color: ReceiptTokens.paper,
      border: Border(
        bottom: BorderSide(
          color: ReceiptTokens.ink,
          width: ReceiptTokens.dividerTotalWidth,
        ),
      ),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: SegmentedToggle<double>(
                value: previewScale,
                options: const [
                  SegmentedOption(value: 1.0, label: '۱.۰×'),
                  SegmentedOption(value: 1.3, label: '۱.۳×'),
                ],
                onChanged: onScaleChanged,
              ),
            ),
            const SizedBox(width: ReceiptTokens.containerGap),
            Expanded(
              child: SegmentedToggle<CurrencyMode>(
                value: previewCurrencyMode,
                options: const [
                  SegmentedOption(value: CurrencyMode.rial, label: 'ریال'),
                  SegmentedOption(value: CurrencyMode.toman, label: 'تومان'),
                ],
                onChanged: onCurrencyModeChanged,
              ),
            ),
          ],
        ),
        const SizedBox(height: ReceiptTokens.containerGap),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ReceiptChip(
                key: const ValueKey('gallery-group-all'),
                label: 'همه',
                kind: ReceiptChipKind.choice,
                selected: selectedGroup == null,
                onPressed: () => onGroupSelected(null),
              ),
              for (final group in ReceiptGalleryGroup.values) ...[
                const SizedBox(width: ReceiptTokens.containerGap),
                ReceiptChip(
                  key: ValueKey('gallery-group-${group.name}'),
                  label: group.code,
                  kind: ReceiptChipKind.choice,
                  selected: selectedGroup == group,
                  onPressed: () => onGroupSelected(group),
                ),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}
