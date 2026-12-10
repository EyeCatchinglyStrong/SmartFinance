import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Active visual design system version.
///
/// Both [receiptV1] (Ink Receipt) and [calmV2] (Calm money) are kept side-by-side
/// so v1 remains intact and testable while v2 is rolled out.
enum AppDesignVersion { receiptV1, calmV2 }

/// ThemeExtension carrying the active [AppDesignVersion] down the widget tree.
@immutable
class AppDesignExtension extends ThemeExtension<AppDesignExtension> {
  const AppDesignExtension({required this.version});

  static const receiptV1 = AppDesignExtension(
    version: AppDesignVersion.receiptV1,
  );
  static const calmV2 = AppDesignExtension(version: AppDesignVersion.calmV2);

  final AppDesignVersion version;

  bool get isCalmV2 => version == AppDesignVersion.calmV2;

  @override
  AppDesignExtension copyWith({AppDesignVersion? version}) =>
      AppDesignExtension(version: version ?? this.version);

  @override
  AppDesignExtension lerp(
    covariant ThemeExtension<AppDesignExtension>? other,
    double t,
  ) {
    if (other is! AppDesignExtension) return this;
    return t < 0.5 ? this : other;
  }
}

extension AppDesignContext on BuildContext {
  AppDesignVersion get designVersion =>
      Theme.of(this).extension<AppDesignExtension>()?.version ??
      AppDesignVersion.receiptV1;

  bool get isCalmV2 => designVersion == AppDesignVersion.calmV2;
}

/// Runtime design system selector.
///
/// Defaults to [AppDesignVersion.receiptV1] in isolated test harnesses and is
/// overridden to [AppDesignVersion.calmV2] in [main.dart].
final designVersionProvider = StateProvider<AppDesignVersion>(
  (ref) => AppDesignVersion.receiptV1,
);
