import 'package:flutter/material.dart';

import '../../../core/theme/receipt_tokens.dart';
import '../../../core/theme/app_design_system.dart';
import '../../../core/theme/calm_tokens.dart';

/// A `go_router`-compatible [Page] that presents a Material modal bottom sheet
/// with sharp Receipt corners, localized barrier semantics, trapped keyboard
/// traversal, and opener focus restoration upon closing.
class ModalBottomSheetPage<T> extends Page<T> {
  const ModalBottomSheetPage({
    super.key,
    super.name,
    super.arguments,
    super.restorationId,
    required this.builder,
    this.barrierLabel,
    this.barrierColor,
    this.backgroundColor,
    this.isScrollControlled = true,
    this.isDismissible = true,
    this.enableDrag = true,
    this.showDragHandle = false,
    this.useSafeArea = true,
    this.constraints,
    this.traversalEdgeBehavior = TraversalEdgeBehavior.closedLoop,
  });

  final WidgetBuilder builder;
  final String? barrierLabel;
  final Color? barrierColor;
  final Color? backgroundColor;
  final bool isScrollControlled;
  final bool isDismissible;
  final bool enableDrag;
  final bool showDragHandle;
  final bool useSafeArea;
  final BoxConstraints? constraints;
  final TraversalEdgeBehavior traversalEdgeBehavior;

  @override
  Route<T> createRoute(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    final isCalm = context.isCalmV2;
    final openerFocus = FocusManager.instance.primaryFocus;
    final navigator = Navigator.of(context);

    return _ReceiptModalBottomSheetRoute<T>(
      builder: builder,
      capturedThemes: InheritedTheme.capture(
        from: context,
        to: navigator.context,
      ),
      isScrollControlled: isScrollControlled,
      barrierLabel: barrierLabel ?? localizations.modalBarrierDismissLabel,
      barrierOnTapHint: localizations.scrimOnTapHint(
        localizations.bottomSheetLabel,
      ),
      backgroundColor:
          backgroundColor ?? (isCalm ? CalmTokens.card : ReceiptTokens.paper),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: isCalm
            ? const BorderRadius.vertical(
                top: Radius.circular(CalmTokens.radiusSheet),
              )
            : BorderRadius.zero,
      ),
      clipBehavior: Clip.hardEdge,
      constraints: constraints,
      isDismissible: isDismissible,
      modalBarrierColor:
          barrierColor ??
          (isCalm
              ? CalmTokens.scrim
              : ReceiptTokens.desk.withValues(alpha: 0.75)),
      enableDrag: enableDrag,
      showDragHandle: showDragHandle,
      settings: this,
      useSafeArea: useSafeArea,
      customTraversalEdgeBehavior: traversalEdgeBehavior,
      openerFocus: openerFocus,
    );
  }
}

/// A `go_router`-compatible [Page] that presents a Material modal dialog
/// with localized barrier semantics, closed-loop focus traversal, and opener
/// focus restoration upon closing.
class DialogPage<T> extends Page<T> {
  const DialogPage({
    super.key,
    super.name,
    super.arguments,
    super.restorationId,
    required this.builder,
    this.barrierLabel,
    this.barrierColor,
    this.barrierDismissible = true,
    this.useSafeArea = true,
    this.traversalEdgeBehavior = TraversalEdgeBehavior.closedLoop,
  });

  final WidgetBuilder builder;
  final String? barrierLabel;
  final Color? barrierColor;
  final bool barrierDismissible;
  final bool useSafeArea;
  final TraversalEdgeBehavior traversalEdgeBehavior;

  @override
  Route<T> createRoute(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    final isCalm = context.isCalmV2;
    final openerFocus = FocusManager.instance.primaryFocus;
    final navigator = Navigator.of(context);

    return _ReceiptDialogRoute<T>(
      context: context,
      builder: builder,
      themes: InheritedTheme.capture(from: context, to: navigator.context),
      barrierColor:
          barrierColor ??
          (isCalm
              ? CalmTokens.scrim
              : ReceiptTokens.desk.withValues(alpha: 0.75)),
      barrierDismissible: barrierDismissible,
      barrierLabel: barrierLabel ?? localizations.modalBarrierDismissLabel,
      useSafeArea: useSafeArea,
      settings: this,
      traversalEdgeBehavior: traversalEdgeBehavior,
      openerFocus: openerFocus,
    );
  }
}

class _ReceiptModalBottomSheetRoute<T> extends ModalBottomSheetRoute<T> {
  _ReceiptModalBottomSheetRoute({
    required super.builder,
    super.capturedThemes,
    super.barrierLabel,
    super.barrierOnTapHint,
    super.backgroundColor,
    super.elevation,
    super.shape,
    super.clipBehavior,
    super.constraints,
    super.modalBarrierColor,
    super.isDismissible = true,
    super.enableDrag = true,
    super.showDragHandle = false,
    required super.isScrollControlled,
    super.settings,
    super.useSafeArea = true,
    required this.customTraversalEdgeBehavior,
    required this.openerFocus,
  });

  final TraversalEdgeBehavior customTraversalEdgeBehavior;
  final FocusNode? openerFocus;

  @override
  TraversalEdgeBehavior? get traversalEdgeBehavior =>
      customTraversalEdgeBehavior;

  @override
  bool didPop(T? result) {
    final popped = super.didPop(result);
    if (popped) {
      _restoreOpenerFocus(openerFocus);
    }
    return popped;
  }
}

class _ReceiptDialogRoute<T> extends DialogRoute<T> {
  _ReceiptDialogRoute({
    required super.context,
    required super.builder,
    super.themes,
    required super.barrierColor,
    super.barrierDismissible = true,
    super.barrierLabel,
    super.useSafeArea = true,
    super.settings,
    super.traversalEdgeBehavior,
    required this.openerFocus,
  });

  final FocusNode? openerFocus;

  @override
  bool didPop(T? result) {
    final popped = super.didPop(result);
    if (popped) {
      _restoreOpenerFocus(openerFocus);
    }
    return popped;
  }
}

void _restoreOpenerFocus(FocusNode? openerFocus) {
  if (openerFocus == null) return;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (openerFocus.context != null &&
        openerFocus.canRequestFocus &&
        FocusManager.instance.primaryFocus != openerFocus) {
      openerFocus.requestFocus();
    }
  });
}
