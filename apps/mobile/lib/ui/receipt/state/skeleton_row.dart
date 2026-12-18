import 'package:flutter/material.dart';

import '../../../core/theme/app_design_system.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../core/theme/receipt_tokens.dart';

/// Pulse cycle duration matching the c02 loading skeleton specification (1.2 s).
const Duration _kSkeletonPulseDuration = Duration(milliseconds: 1200);

/// Static fallback opacity when reduced motion is enabled.
const double _kSkeletonReducedMotionOpacity = 0.28;

final Animatable<double> _skeletonOpacityTween = TweenSequence<double>([
  TweenSequenceItem(
    tween: Tween<double>(
      begin: 0.35,
      end: 0.15,
    ).chain(CurveTween(curve: const Cubic(0.4, 0.0, 0.6, 1.0))),
    weight: 50,
  ),
  TweenSequenceItem(
    tween: Tween<double>(
      begin: 0.15,
      end: 0.35,
    ).chain(CurveTween(curve: const Cubic(0.4, 0.0, 0.6, 1.0))),
    weight: 50,
  ),
]);

/// Shares a single 1.2 s pulse [Animation] across all skeleton placeholders in a slip.
class SkeletonPulseScope extends InheritedWidget {
  const SkeletonPulseScope({
    super.key,
    required this.opacity,
    required super.child,
  });

  final Animation<double> opacity;

  static Animation<double>? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SkeletonPulseScope>()?.opacity;

  static Animation<double> of(BuildContext context) =>
      maybeOf(context) ??
      const AlwaysStoppedAnimation(_kSkeletonReducedMotionOpacity);

  @override
  bool updateShouldNotify(covariant SkeletonPulseScope oldWidget) =>
      oldWidget.opacity != opacity;
}

/// Hosts a single 1.2 s pulse controller that respects [MediaQuery.disableAnimations].
class SkeletonPulseHost extends StatefulWidget {
  const SkeletonPulseHost({super.key, required this.child});

  final Widget child;

  @override
  State<SkeletonPulseHost> createState() => _SkeletonPulseHostState();
}

class _SkeletonPulseHostState extends State<SkeletonPulseHost>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _kSkeletonPulseDuration,
  );
  late final Animation<double> _pulseAnimation = _skeletonOpacityTween.animate(
    _controller,
  );
  bool _animationsDisabled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disabled = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disabled != _animationsDisabled ||
        (!_controller.isAnimating && !disabled)) {
      _animationsDisabled = disabled;
      if (disabled) {
        _controller.stop();
      } else if (!_controller.isAnimating) {
        _controller.repeat();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SkeletonPulseScope(
    opacity: _animationsDisabled
        ? const AlwaysStoppedAnimation<double>(_kSkeletonReducedMotionOpacity)
        : _pulseAnimation,
    child: widget.child,
  );
}

/// Rectangular 0px-radius placeholder block animated by [SkeletonPulseScope].
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({super.key, this.width, required this.height});

  final double? width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final animation = SkeletonPulseScope.of(context);
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, _) => SizedBox(
          width: width,
          height: height,
          child: context.isCalmV2
              ? DecoratedBox(
                  decoration: BoxDecoration(
                    color: CalmTokens.faint.withValues(alpha: animation.value),
                    borderRadius: BorderRadius.circular(CalmTokens.radiusSm),
                  ),
                )
              : ColoredBox(
                  color: ReceiptTokens.fadedInk.withValues(
                    alpha: animation.value,
                  ),
                ),
        ),
      ),
    );
  }
}

/// Single loading placeholder row matching a receipt ledger entry (c02).
class SkeletonRow extends StatelessWidget {
  const SkeletonRow({
    super.key,
    this.titleWidth = 112,
    this.subtitleWidth = 64,
    this.amountWidth = 64,
    this.metaWidth = 40,
    this.showIcon = true,
    this.showLeader = true,
  });

  final double titleWidth;
  final double subtitleWidth;
  final double amountWidth;
  final double metaWidth;
  final bool showIcon;
  final bool showLeader;

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: const EdgeInsets.all(10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (showIcon) ...[
            const SkeletonBox(width: 28, height: 28),
            const SizedBox(width: 8),
          ],
          Flexible(
            flex: 3,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: titleWidth, height: 12),
                const SizedBox(height: 4),
                SkeletonBox(width: subtitleWidth, height: 8),
              ],
            ),
          ),
          if (showLeader)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: ReceiptTokens.leaderHorizontalPadding,
                ),
                child: CustomPaint(
                  painter: const _SkeletonLeaderPainter(),
                  child: const SizedBox(height: 2, width: double.infinity),
                ),
              ),
            )
          else
            const Spacer(),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              SkeletonBox(width: amountWidth, height: 14),
              const SizedBox(height: 4),
              SkeletonBox(width: metaWidth, height: 8),
            ],
          ),
        ],
      ),
    );

    if (SkeletonPulseScope.maybeOf(context) != null) {
      return content;
    }
    return Semantics(
      label: 'در حال بارگذاری',
      excludeSemantics: true,
      child: SkeletonPulseHost(child: content),
    );
  }
}

class _SkeletonLeaderPainter extends CustomPainter {
  const _SkeletonLeaderPainter();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0) return;
    final y = size.height / 2;
    final paint = Paint()
      ..color = ReceiptTokens.ink.withValues(alpha: 0.25)
      ..strokeWidth = ReceiptTokens.dividerTotalWidth;
    const step = ReceiptTokens.dividerDotWidth + ReceiptTokens.dividerDotGap;
    for (var x = 0.0; x < size.width; x += step) {
      final end = (x + ReceiptTokens.dividerDotWidth).clamp(0.0, size.width);
      canvas.drawLine(Offset(x, y), Offset(end, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SkeletonLeaderPainter oldDelegate) => false;
}
