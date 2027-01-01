import 'package:flutter/material.dart';

import 'calm_tokens.dart';

/// Floating circular white icon button used in Calm money v2 headers (Figma S02-S15).
class CalmCircleButton extends StatelessWidget {
  const CalmCircleButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
    this.iconColor,
    this.showBadge = false,
    this.size = 40,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback? onTap;
  final Color? iconColor;
  final bool showBadge;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      enabled: onTap != null,
      label: semanticLabel,
      child: Material(
        color: CalmTokens.card,
        shape: const CircleBorder(),
        shadowColor: const Color(0x14101828),
        elevation: 2,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: size,
            height: size,
            child: Stack(
              alignment: Alignment.center,
              children: [
                ExcludeSemantics(
                  child: Icon(
                    icon,
                    size: 20,
                    color: iconColor ?? CalmTokens.ink,
                  ),
                ),
                if (showBadge)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: CalmTokens.red,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Circular soft-tinted category/icon badge used in Calm v2 transaction rows and details.
class CalmCategoryIcon extends StatelessWidget {
  const CalmCategoryIcon({
    super.key,
    required this.categoryId,
    this.size = 40,
    this.iconSize = 20,
  });

  final String categoryId;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final style = _styleFor(categoryId);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: style.bg, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: Icon(style.icon, color: style.fg, size: iconSize),
    );
  }

  static ({IconData icon, Color bg, Color fg}) _styleFor(String id) {
    final key = id.toLowerCase().trim();
    if (key.contains('cafe') ||
        key.contains('coffee') ||
        key.contains('کافه')) {
      return (
        icon: Icons.coffee_outlined,
        bg: CalmTokens.orange50,
        fg: CalmTokens.orange,
      );
    }
    if (key.contains('grocer') ||
        key.contains('supermarket') ||
        key.contains('خواربار') ||
        key.contains('سوپرمارکت')) {
      return (
        icon: Icons.shopping_cart_outlined,
        bg: CalmTokens.pink50,
        fg: CalmTokens.pink,
      );
    }
    if (key.contains('food') ||
        key.contains('dining') ||
        key.contains('restaurant') ||
        key.contains('خوراک') ||
        key.contains('رستوران') ||
        key.contains('غذا')) {
      return (
        icon: Icons.restaurant_outlined,
        bg: CalmTokens.orange50,
        fg: CalmTokens.orange,
      );
    }
    if (key.contains('shop') || key.contains('خرید')) {
      return (
        icon: Icons.shopping_bag_outlined,
        bg: CalmTokens.pink50,
        fg: CalmTokens.pink,
      );
    }
    if (key.contains('transport') ||
        key.contains('taxi') ||
        key.contains('travel') ||
        key.contains('حمل') ||
        key.contains('رفت')) {
      return (
        icon: Icons.directions_car_outlined,
        bg: CalmTokens.teal50,
        fg: CalmTokens.teal,
      );
    }
    if (key.contains('transfer') ||
        key.contains('انتقال') ||
        key.contains('جابه‌جایی')) {
      return (
        icon: Icons.swap_horiz_rounded,
        bg: CalmTokens.teal50,
        fg: CalmTokens.teal,
      );
    }
    if (key.contains('salary') ||
        key.contains('income') ||
        key.contains('حقوق') ||
        key.contains('درآمد')) {
      return (
        icon: Icons.work_outline_rounded,
        bg: CalmTokens.green50,
        fg: CalmTokens.green,
      );
    }
    if (key.contains('entertain') ||
        key.contains('media') ||
        key.contains('سرگرمی')) {
      return (
        icon: Icons.play_circle_outline_rounded,
        bg: CalmTokens.pink50,
        fg: CalmTokens.pink,
      );
    }
    if (key.contains('health') ||
        key.contains('medical') ||
        key.contains('سلامت') ||
        key.contains('درمان')) {
      return (
        icon: Icons.favorite_border_rounded,
        bg: CalmTokens.red50,
        fg: CalmTokens.red,
      );
    }
    if (key.contains('bill') ||
        key.contains('util') ||
        key.contains('telecom') ||
        key.contains('internet') ||
        key.contains('قبض') ||
        key.contains('قبوض')) {
      return (
        icon: Icons.bolt_outlined,
        bg: CalmTokens.purple50,
        fg: CalmTokens.purple,
      );
    }
    if (key.contains('hous') || key.contains('rent') || key.contains('خانه') || key.contains('خونه')) {
      return (
        icon: Icons.home_outlined,
        bg: CalmTokens.purple50,
        fg: CalmTokens.purple,
      );
    }
    if (key.contains('crypto') || key.contains('رمزارز')) {
      return (
        icon: Icons.currency_bitcoin_rounded,
        bg: CalmTokens.amber50,
        fg: CalmTokens.amberDark,
      );
    }
    return (
      icon: Icons.receipt_long_outlined,
      bg: CalmTokens.primary50,
      fg: CalmTokens.primary,
    );
  }
}

/// Soft pill badge matching Figma Calm v2 (`حدس هوشمند`, `فقط مشاهده`, `۱ از ۳`).
class CalmPillBadge extends StatelessWidget {
  const CalmPillBadge({
    super.key,
    required this.label,
    this.backgroundColor = CalmTokens.primary50,
    this.foregroundColor = CalmTokens.primary,
    this.icon,
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(CalmTokens.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: foregroundColor),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: foregroundColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Standard white elevated rounded card used across all Calm v2 screens.
class CalmCard extends StatelessWidget {
  const CalmCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 20,
    this.color = CalmTokens.card,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: CalmTokens.cardShadow,
      ),
      child: child,
    );
  }
}

/// Full-width Indigo pill primary CTA button (Figma S05, S06, S09).
class CalmPillButton extends StatelessWidget {
  const CalmPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.backgroundColor = CalmTokens.primary,
    this.foregroundColor = CalmTokens.card,
    this.height = 50,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color backgroundColor;
  final Color foregroundColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: backgroundColor,
          foregroundColor: foregroundColor,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(CalmTokens.radiusPill),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 18),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
