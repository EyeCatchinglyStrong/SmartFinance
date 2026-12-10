import 'package:flutter/material.dart';

import '../../../core/theme/app_design_system.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../core/theme/receipt_tokens.dart';
import '../text/amount_text.dart';
import '../util/ltr_island.dart';

/// A single one-tap suggestion option inside a [ReviewCard] (e.g. P2P quick picks).
class ReviewSuggestionOption {
  const ReviewSuggestionOption({
    required this.label,
    required this.onPressed,
    this.selected = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool selected;
}

/// Review queue card for low-confidence AI, P2P, and fee transactions (S03).
class ReviewCard extends StatelessWidget {
  const ReviewCard({
    super.key,
    required this.merchant,
    required this.subtitle,
    required this.amountMinor,
    required this.direction,
    required this.suggestionTitle,
    this.stamp,
    this.confidence,
    this.suggestedCategory,
    this.suggestionLabel = 'دسته‌بندی پیشنهادی:',
    this.rationale,
    this.options = const [],
    this.primaryAction,
    this.secondaryAction,
    this.auxiliaryActions = const [],
  });

  final String merchant;
  final String subtitle;
  final int amountMinor;
  final AmountDirection direction;
  final String suggestionTitle;
  final Widget? stamp;
  final Widget? confidence;
  final Widget? suggestedCategory;
  final String suggestionLabel;
  final String? rationale;
  final List<ReviewSuggestionOption> options;
  final Widget? primaryAction;
  final Widget? secondaryAction;
  final List<Widget> auxiliaryActions;

  @override
  Widget build(BuildContext context) {
    final isV2 = context.isCalmV2;
    final merchantText = Text(
      merchant,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: isV2 ? CalmTokens.ink : ReceiptTokens.ink,
        fontSize: 16,
        fontWeight: FontWeight.bold,
      ),
    );
    final merchantLabel = isLatinOnlyText(merchant)
        ? LtrIsland(child: merchantText)
        : merchantText;

    return Container(
      padding: EdgeInsets.all(isV2 ? 16 : 12),
      decoration: isV2
          ? BoxDecoration(
              color: CalmTokens.card,
              borderRadius: BorderRadius.circular(CalmTokens.radiusLg),
              boxShadow: CalmTokens.cardShadow,
            )
          : BoxDecoration(
              color: ReceiptTokens.paper,
              border: Border.all(
                color: ReceiptTokens.ink,
                width: ReceiptTokens.actionBorderWidth,
              ),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Flexible(child: merchantLabel),
                        if (stamp != null) ...[
                          const SizedBox(width: 8),
                          stamp!,
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: ReceiptTokens.fadedInk,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              AmountText(
                minor: amountMinor,
                direction: direction,
                size: AmountSize.m,
              ),
            ],
          ),
          const SizedBox(height: 12),
          CustomPaint(
            foregroundPainter: const _DashedBlueBorderPainter(),
            child: ColoredBox(
              color: ReceiptTokens.softYellow,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.auto_awesome_outlined,
                                size: ReceiptTokens.chipIconSize,
                                color: ReceiptTokens.blueText,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  suggestionTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: ReceiptTokens.blueText,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (confidence != null) ...[
                          const SizedBox(width: 8),
                          confidence!,
                        ],
                      ],
                    ),
                    if (suggestedCategory != null) ...[
                      const SizedBox(height: 8),
                      CustomPaint(
                        painter: const _DashedBlueHorizontalLinePainter(),
                        child: const SizedBox(height: 1, width: double.infinity),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Text(
                            suggestionLabel,
                            style: const TextStyle(
                              color: ReceiptTokens.ink,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(child: suggestedCategory!),
                        ],
                      ),
                    ],
                    if (rationale != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        rationale!,
                        style: const TextStyle(
                          color: ReceiptTokens.fadedInk,
                          fontSize: 12,
                        ),
                      ),
                    ],
                    if (options.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final option in options)
                            _ReviewOptionButton(option: option),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          if (primaryAction != null ||
              secondaryAction != null ||
              auxiliaryActions.isNotEmpty) ...[
            const SizedBox(height: 12),
            ?primaryAction,
            if (primaryAction != null && secondaryAction != null)
              const SizedBox(height: 8),
            ?secondaryAction,
            if (auxiliaryActions.isNotEmpty) ...[
              if (primaryAction != null || secondaryAction != null)
                const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                children: auxiliaryActions,
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _ReviewOptionButton extends StatelessWidget {
  const _ReviewOptionButton({required this.option});

  final ReviewSuggestionOption option;

  @override
  Widget build(BuildContext context) {
    final enabled = option.onPressed != null;
    final background = option.selected
        ? ReceiptTokens.ink
        : ReceiptTokens.paper;
    final foreground = option.selected
        ? ReceiptTokens.paper
        : (enabled
              ? ReceiptTokens.ink
              : ReceiptTokens.fadedInk.withValues(alpha: 0.55));
    final borderColor = enabled
        ? ReceiptTokens.ink
        : ReceiptTokens.fadedInk.withValues(alpha: 0.4);

    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      selected: option.selected,
      label: option.label,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: ReceiptTokens.minTouchTarget,
          minWidth: ReceiptTokens.minTouchTarget,
        ),
        child: Material(
          type: MaterialType.transparency,
          clipBehavior: Clip.hardEdge,
          child: Ink(
            decoration: BoxDecoration(
              color: background,
              border: Border.all(
                color: borderColor,
                width: option.selected
                    ? ReceiptTokens.actionBorderWidth
                    : ReceiptTokens.actionThinBorderWidth,
              ),
            ),
            child: InkWell(
              onTap: option.onPressed,
              overlayColor: WidgetStatePropertyAll(
                (option.selected ? ReceiptTokens.paper : ReceiptTokens.ink)
                    .withValues(alpha: 0.1),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: ReceiptTokens.chipHorizontalPadding,
                  vertical: ReceiptTokens.chipVerticalPadding,
                ),
                child: ExcludeSemantics(
                  child: Center(
                    widthFactor: 1,
                    child: Text(
                      option.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: foreground,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedBlueBorderPainter extends CustomPainter {
  const _DashedBlueBorderPainter();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    const strokeWidth = ReceiptTokens.actionBorderWidth;
    final half = strokeWidth / 2;
    final paint = Paint()
      ..color = ReceiptTokens.blue
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    _drawDashedSegment(
      canvas,
      Offset(half, half),
      Offset(size.width - half, half),
      paint,
    );
    _drawDashedSegment(
      canvas,
      Offset(size.width - half, half),
      Offset(size.width - half, size.height - half),
      paint,
    );
    _drawDashedSegment(
      canvas,
      Offset(size.width - half, size.height - half),
      Offset(half, size.height - half),
      paint,
    );
    _drawDashedSegment(
      canvas,
      Offset(half, size.height - half),
      Offset(half, half),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _DashedBlueBorderPainter oldDelegate) => false;
}

class _DashedBlueHorizontalLinePainter extends CustomPainter {
  const _DashedBlueHorizontalLinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0) return;
    final paint = Paint()
      ..color = ReceiptTokens.blue.withValues(alpha: 0.4)
      ..strokeWidth = ReceiptTokens.dividerThinWidth;
    _drawDashedSegment(
      canvas,
      Offset(0, size.height / 2),
      Offset(size.width, size.height / 2),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _DashedBlueHorizontalLinePainter oldDelegate) =>
      false;
}

void _drawDashedSegment(Canvas canvas, Offset start, Offset end, Paint paint) {
  final delta = end - start;
  final total = delta.distance;
  if (total <= 0) return;
  final dir = delta / total;
  const step = ReceiptTokens.dividerDashWidth + ReceiptTokens.dividerDashGap;
  for (var dist = 0.0; dist < total; dist += step) {
    final segEnd = (dist + ReceiptTokens.dividerDashWidth).clamp(0.0, total);
    canvas.drawLine(start + dir * dist, start + dir * segEnd, paint);
  }
}
