import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import 'shine.dart';

enum AppButtonVariant { primary, secondary, text }

class AppButton extends StatefulWidget {
  final String text;
  final VoidCallback? onTap;
  final AppButtonVariant variant;
  final bool isLoading;
  final bool isDisabled;
  final bool success;
  final Widget? icon;
  final double? width;
  final double height;

  const AppButton({
    super.key,
    required this.text,
    this.onTap,
    this.variant = AppButtonVariant.primary,
    this.isLoading = false,
    this.isDisabled = false,
    this.success = false,
    this.icon,
    this.width,
    this.height = 56.0,
  });

  const AppButton.secondary({
    super.key,
    required this.text,
    this.onTap,
    this.isLoading = false,
    this.isDisabled = false,
    this.success = false,
    this.icon,
    this.width,
    this.height = 56.0,
  }) : variant = AppButtonVariant.secondary;

  const AppButton.text({
    super.key,
    required this.text,
    this.onTap,
    this.isLoading = false,
    this.isDisabled = false,
    this.success = false,
    this.icon,
    this.width,
    this.height = 56.0,
  }) : variant = AppButtonVariant.text;

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton> with TickerProviderStateMixin {
  late final AnimationController _pressCtrl;
  late final Animation<double> _pressScale;
  late final AnimationController _successCtrl;
  late final Animation<double> _successScale;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _pressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
      reverseDuration: const Duration(milliseconds: 250),
    );
    _pressScale = Tween<double>(begin: 1.0, end: 0.96).animate(
      CurvedAnimation(
        parent: _pressCtrl,
        curve: Curves.easeOut,
        reverseCurve: Curves.easeOutBack,
      ),
    );

    _successCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _successScale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.06), weight: 50),
      TweenSequenceItem(tween: Tween(begin: 1.06, end: 1.0), weight: 50),
    ]).animate(CurvedAnimation(parent: _successCtrl, curve: Curves.easeInOut));

    if (widget.success) {
      _successCtrl.forward(from: 0);
    }
  }

  @override
  void didUpdateWidget(AppButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.success && widget.success) {
      _successCtrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pressCtrl.dispose();
    _successCtrl.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails _) {
    if (widget.isDisabled || widget.isLoading) return;
    try {
      HapticFeedback.lightImpact();
    } catch (_) {}
    setState(() => _isPressed = true);
    _pressCtrl.forward();
  }

  void _handleTapUp(TapUpDetails _) {
    if (widget.isDisabled || widget.isLoading) return;
    setState(() => _isPressed = false);
    _pressCtrl.reverse();
    widget.onTap?.call();
  }

  void _handleTapCancel() {
    if (widget.isDisabled || widget.isLoading) return;
    setState(() => _isPressed = false);
    _pressCtrl.reverse();
  }

  Color _getBackgroundColor() {
    switch (widget.variant) {
      case AppButtonVariant.primary:
        return _isPressed ? AppTheme.primaryDark : AppTheme.primary;
      case AppButtonVariant.secondary:
        return _isPressed
            ? AppTheme.primary.withOpacity(0.14)
            : AppTheme.primary.withOpacity(0.08);
      case AppButtonVariant.text:
        return _isPressed ? AppTheme.primary.withOpacity(0.08) : Colors.transparent;
    }
  }

  Color _getTextColor() {
    switch (widget.variant) {
      case AppButtonVariant.primary:
        return Colors.white;
      case AppButtonVariant.secondary:
      case AppButtonVariant.text:
        return AppTheme.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final textColor = _getTextColor();

    Widget content = AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      child: widget.isLoading
          ? SizedBox(
              key: const ValueKey('loading'),
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: textColor,
              ),
            )
          : Row(
              key: const ValueKey('content'),
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (widget.icon != null) ...[
                  widget.icon!,
                  const SizedBox(width: 8),
                ],
                Text(
                  widget.text,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: textColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
    );

    Widget button = AnimatedContainer(
      duration: const Duration(milliseconds: 100),
      curve: Curves.easeOut,
      width: widget.width,
      constraints: BoxConstraints(minHeight: widget.height),
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
      decoration: BoxDecoration(
        color: _getBackgroundColor(),
        borderRadius: BorderRadius.circular(18),
      ),
      alignment: Alignment.center,
      child: content,
    );

    if (!disableAnimations) {
      button = ScaleTransition(
        scale: _successScale,
        child: ScaleTransition(
          scale: _pressScale,
          child: button,
        ),
      );
    }

    if (widget.isDisabled) {
      return Opacity(
        opacity: 0.4,
        child: button,
      );
    }

    if (widget.variant == AppButtonVariant.primary && !widget.isLoading) {
      button = Shine(
        period: const Duration(seconds: 4),
        intensity: 0.22,
        child: button,
      );
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: _handleTapDown,
      onTapUp: _handleTapUp,
      onTapCancel: _handleTapCancel,
      child: button,
    );
  }
}
