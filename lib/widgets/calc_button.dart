import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';

enum KeyKind { digit, function, operator, equals }

/// A rounded key with subtle depth that sinks and dims when pressed.
class CalcButton extends StatefulWidget {
  const CalcButton({
    super.key,
    required this.label,
    required this.kind,
    required this.onPressed,
    this.icon,
    this.semanticLabel,
  });

  final String label;
  final IconData? icon;
  final KeyKind kind;
  final VoidCallback onPressed;
  final String? semanticLabel;

  @override
  State<CalcButton> createState() => _CalcButtonState();
}

class _CalcButtonState extends State<CalcButton> {
  bool _pressed = false;

  void _setPressed(bool v) {
    if (_pressed != v) setState(() => _pressed = v);
  }

  ({Color? color, Gradient? gradient, Color fg, Color glow}) get _style {
    switch (widget.kind) {
      case KeyKind.digit:
        return (
          color: Palette.keyDigit,
          gradient: null,
          fg: Palette.text,
          glow: Colors.transparent,
        );
      case KeyKind.function:
        return (
          color: Palette.keyFunction,
          gradient: null,
          fg: Palette.gold,
          glow: Colors.transparent,
        );
      case KeyKind.operator:
        return (
          color: Palette.keyOperator,
          gradient: null,
          fg: Palette.gold,
          glow: const Color(0x14E9C987),
        );
      case KeyKind.equals:
        return (
          color: null,
          gradient: Palette.goldGradient,
          fg: const Color(0xFF1B1405),
          glow: const Color(0x55E9C987),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _style;
    final isEquals = widget.kind == KeyKind.equals;
    final child = widget.icon != null
        ? Icon(widget.icon, size: 26, color: s.fg)
        : Text(
            widget.label,
            style: inter(
              size: widget.kind == KeyKind.operator || isEquals ? 30 : 28,
              weight: widget.kind == KeyKind.digit ? 400 : 500,
              color: s.fg,
            ),
          );

    return Semantics(
      button: true,
      label: widget.semanticLabel ?? widget.label,
      excludeSemantics: true,
      onTap: widget.onPressed,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setPressed(true),
        onTapCancel: () => _setPressed(false),
        onTapUp: (_) => _setPressed(false),
        onTap: () {
          HapticFeedback.selectionClick();
          widget.onPressed();
        },
        child: AnimatedScale(
          scale: _pressed ? 0.94 : 1,
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOut,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            curve: Curves.easeOut,
            decoration: BoxDecoration(
              color: s.color,
              gradient: s.gradient,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(
                color: _pressed ? Palette.strokeStrong : Palette.stroke,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: _pressed ? 0.15 : 0.45),
                  blurRadius: _pressed ? 4 : 14,
                  offset: Offset(0, _pressed ? 1 : 6),
                ),
                if (s.glow != Colors.transparent)
                  BoxShadow(
                    color: s.glow,
                    blurRadius: _pressed ? 8 : 20,
                    spreadRadius: -2,
                  ),
              ],
            ),
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              color: Colors.white.withValues(alpha: _pressed ? 0.07 : 0),
            ),
            alignment: Alignment.center,
            child: child,
          ),
        ),
      ),
    );
  }
}
