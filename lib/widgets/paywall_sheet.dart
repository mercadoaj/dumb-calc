import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../payment_validators.dart';
import '../theme.dart';

/// Opens the mock paywall. Resolves to true once the fake payment completes.
Future<bool> showPaywall(BuildContext context, {required String expression}) async {
  final paid = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.65),
    constraints: const BoxConstraints(maxWidth: 520),
    sheetAnimationStyle: const AnimationStyle(
      duration: Duration(milliseconds: 480),
      curve: Curves.easeOutCubic,
      reverseDuration: Duration(milliseconds: 260),
      reverseCurve: Curves.easeInCubic,
    ),
    builder: (_) => PaywallSheet(expression: expression),
  );
  return paid ?? false;
}

enum _PayState { idle, processing, success }

class PaywallSheet extends StatefulWidget {
  const PaywallSheet({super.key, required this.expression});

  final String expression;

  static const priceLabel = r'$0.99';

  @override
  State<PaywallSheet> createState() => _PaywallSheetState();
}

class _PaywallSheetState extends State<PaywallSheet> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _number = TextEditingController();
  final _expiry = TextEditingController();
  final _cvc = TextEditingController();
  final _numberFocus = FocusNode();
  final _expiryFocus = FocusNode();
  final _cvcFocus = FocusNode();

  _PayState _state = _PayState.idle;
  bool _submitted = false;

  @override
  void dispose() {
    _name.dispose();
    _number.dispose();
    _expiry.dispose();
    _cvc.dispose();
    _numberFocus.dispose();
    _expiryFocus.dispose();
    _cvcFocus.dispose();
    super.dispose();
  }

  String get _cardDigits => PaymentValidators.digitsOnly(_number.text);

  Future<void> _pay() async {
    FocusScope.of(context).unfocus();
    setState(() => _submitted = true);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _state = _PayState.processing);
    await Future<void>.delayed(const Duration(milliseconds: 1400));
    if (!mounted) return;
    setState(() => _state = _PayState.success);
    await Future<void>.delayed(const Duration(milliseconds: 750));
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final busy = _state != _PayState.idle;

    return PopScope(
      canPop: !busy,
      child: AnimatedPadding(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        padding: EdgeInsets.only(bottom: bottomInset),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Palette.surfaceHigh, Palette.surface],
            ),
            border: const Border(top: BorderSide(color: Palette.strokeStrong)),
            boxShadow: [
              BoxShadow(
                color: Palette.gold.withValues(alpha: 0.08),
                blurRadius: 40,
                offset: const Offset(0, -8),
              ),
            ],
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
            child: Form(
              key: _formKey,
              autovalidateMode: _submitted
                  ? AutovalidateMode.onUserInteraction
                  : AutovalidateMode.disabled,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Palette.strokeStrong,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  _Header(expression: widget.expression),
                  const SizedBox(height: 20),
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 380),
                      child: _CardPreview(
                        name: _name,
                        number: _number,
                        expiry: _expiry,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  _field(
                    controller: _name,
                    label: 'Name on card',
                    hint: 'Alex Morgan',
                    icon: Icons.person_outline_rounded,
                    enabled: !busy,
                    keyboardType: TextInputType.name,
                    textInputAction: TextInputAction.next,
                    capitalization: TextCapitalization.words,
                    validator: PaymentValidators.name,
                    onSubmitted: (_) => _numberFocus.requestFocus(),
                  ),
                  const SizedBox(height: 12),
                  _field(
                    controller: _number,
                    focusNode: _numberFocus,
                    label: 'Card number',
                    hint: '1234 5678 9012 3456',
                    icon: Icons.credit_card_rounded,
                    enabled: !busy,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    formatters: [_CardNumberFormatter()],
                    validator: PaymentValidators.cardNumber,
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _expiryFocus.requestFocus(),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _field(
                          controller: _expiry,
                          focusNode: _expiryFocus,
                          label: 'Expiry',
                          hint: 'MM/YY',
                          icon: Icons.calendar_today_rounded,
                          enabled: !busy,
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.next,
                          formatters: [_ExpiryFormatter()],
                          validator: PaymentValidators.expiry,
                          onSubmitted: (_) => _cvcFocus.requestFocus(),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _field(
                          controller: _cvc,
                          focusNode: _cvcFocus,
                          label: 'CVC',
                          hint: _cardDigits.startsWith('34') ||
                                  _cardDigits.startsWith('37')
                              ? '1234'
                              : '123',
                          icon: Icons.lock_outline_rounded,
                          enabled: !busy,
                          obscure: true,
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.done,
                          formatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(4),
                          ],
                          validator: (v) =>
                              PaymentValidators.cvc(v, _cardDigits),
                          onSubmitted: (_) => _pay(),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  _PayButton(state: _state, onPressed: _pay),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed:
                        busy ? null : () => Navigator.of(context).pop(false),
                    style: TextButton.styleFrom(
                      foregroundColor: Palette.textMuted,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: Text('Not now', style: inter(size: 15, weight: 500, color: Palette.textMuted)),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.shield_outlined,
                          size: 14, color: Palette.textFaint),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Demo only. No payment is processed; card details are never stored or sent.',
                          textAlign: TextAlign.center,
                          style: inter(
                            size: 12,
                            color: Palette.textFaint,
                            height: 1.4,
                            features: const [],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    required bool enabled,
    required String? Function(String?) validator,
    FocusNode? focusNode,
    TextInputType? keyboardType,
    TextInputAction? textInputAction,
    TextCapitalization capitalization = TextCapitalization.none,
    List<TextInputFormatter>? formatters,
    bool obscure = false,
    ValueChanged<String>? onChanged,
    ValueChanged<String>? onSubmitted,
  }) {
    return TextFormField(
      controller: controller,
      focusNode: focusNode,
      enabled: enabled,
      obscureText: obscure,
      autocorrect: false,
      enableSuggestions: false,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      textCapitalization: capitalization,
      inputFormatters: formatters,
      validator: validator,
      onChanged: onChanged,
      onFieldSubmitted: onSubmitted,
      style: inter(size: 16, weight: 500),
      cursorColor: Palette.gold,
      decoration: _decoration(label: label, hint: hint, icon: icon),
    );
  }

  InputDecoration _decoration({
    required String label,
    required String hint,
    required IconData icon,
  }) {
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: c, width: w),
        );
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: inter(size: 14, color: Palette.textMuted, features: const []),
      floatingLabelStyle:
          inter(size: 14, color: Palette.gold, features: const []),
      hintStyle: inter(size: 16, color: Palette.textFaint),
      errorStyle: inter(size: 12, color: Palette.danger, features: const []),
      prefixIcon: Icon(icon, size: 20, color: Palette.textMuted),
      filled: true,
      fillColor: Palette.background.withValues(alpha: 0.55),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      enabledBorder: border(Palette.stroke),
      disabledBorder: border(Palette.stroke),
      focusedBorder: border(Palette.gold, 1.5),
      errorBorder: border(Palette.danger.withValues(alpha: 0.7)),
      focusedErrorBorder: border(Palette.danger, 1.5),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.expression});

  final String expression;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            gradient: Palette.goldGradient,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: Palette.gold.withValues(alpha: 0.35),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: const Icon(Icons.lock_open_rounded,
              color: Color(0xFF1B1405), size: 26),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Unlock your result',
                style: inter(size: 22, weight: 600, letterSpacing: -0.4, features: const []),
              ),
              const SizedBox(height: 4),
              Text(
                '$expression = ••••',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: inter(size: 14, color: Palette.textMuted),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: Palette.gold.withValues(alpha: 0.12),
            border: Border.all(color: Palette.gold.withValues(alpha: 0.35)),
          ),
          child: Text(
            PaywallSheet.priceLabel,
            style: inter(size: 15, weight: 600, color: Palette.gold),
          ),
        ),
      ],
    );
  }
}

class _CardPreview extends StatelessWidget {
  const _CardPreview({
    required this.name,
    required this.number,
    required this.expiry,
  });

  final TextEditingController name;
  final TextEditingController number;
  final TextEditingController expiry;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([name, number, expiry]),
      builder: (context, _) {
        final digits = PaymentValidators.digitsOnly(number.text);
        final amex = PaymentValidators.isAmex(digits);
        final template = amex ? '•••• •••••• •••••' : '•••• •••• •••• ••••';
        final shown = StringBuffer();
        var di = 0;
        for (final ch in template.split('')) {
          if (ch == '•' && di < digits.length) {
            shown.write(digits[di++]);
          } else {
            shown.write(ch);
          }
        }
        final holder = name.text.trim().isEmpty
            ? 'YOUR NAME'
            : name.text.trim().toUpperCase();
        final exp = expiry.text.isEmpty ? 'MM/YY' : expiry.text;

        return AspectRatio(
          aspectRatio: 1.9,
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF2E3550), Color(0xFF151927)],
              ),
              border: Border.all(color: Palette.strokeStrong),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.5),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      width: 38,
                      height: 28,
                      decoration: BoxDecoration(
                        gradient: Palette.goldGradient,
                        borderRadius: BorderRadius.circular(7),
                      ),
                    ),
                    Text(
                      PaymentValidators.brand(digits),
                      style: inter(
                        size: 13,
                        weight: 700,
                        color: Palette.textMuted,
                        letterSpacing: 1.6,
                        features: const [],
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    shown.toString(),
                    style: inter(size: 22, weight: 500, letterSpacing: 2),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        holder,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: inter(
                          size: 13,
                          weight: 500,
                          letterSpacing: 1,
                          color: Palette.text.withValues(alpha: 0.85),
                          features: const [],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      exp,
                      style: inter(
                        size: 13,
                        weight: 500,
                        letterSpacing: 1,
                        color: Palette.text.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PayButton extends StatefulWidget {
  const _PayButton({required this.state, required this.onPressed});

  final _PayState state;
  final VoidCallback onPressed;

  @override
  State<_PayButton> createState() => _PayButtonState();
}

class _PayButtonState extends State<_PayButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final idle = widget.state == _PayState.idle;
    final success = widget.state == _PayState.success;
    const fg = Color(0xFF1B1405);

    final Widget content;
    switch (widget.state) {
      case _PayState.idle:
        content = Row(
          key: const ValueKey('idle'),
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_rounded, size: 18, color: fg),
            const SizedBox(width: 10),
            Text(
              'Pay ${PaywallSheet.priceLabel}',
              style: inter(size: 17, weight: 600, color: fg, features: const []),
            ),
          ],
        );
      case _PayState.processing:
        content = const SizedBox(
          key: ValueKey('processing'),
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2.5, color: fg),
        );
      case _PayState.success:
        content = Row(
          key: const ValueKey('success'),
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle_rounded, size: 22, color: fg),
            const SizedBox(width: 10),
            Text('Payment complete',
                style: inter(size: 17, weight: 600, color: fg, features: const [])),
          ],
        );
    }

    return Semantics(
      button: true,
      enabled: idle,
      label: 'Pay ${PaywallSheet.priceLabel}',
      excludeSemantics: true,
      onTap: idle ? widget.onPressed : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: idle ? (_) => setState(() => _pressed = true) : null,
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) => setState(() => _pressed = false),
        onTap: idle ? widget.onPressed : null,
        child: AnimatedScale(
          scale: _pressed ? 0.97 : 1,
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOut,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
            height: 58,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: success
                  ? const LinearGradient(
                      colors: [Color(0xFF8FE6BF), Palette.success])
                  : Palette.goldGradient,
              boxShadow: [
                BoxShadow(
                  color: (success ? Palette.success : Palette.gold)
                      .withValues(alpha: _pressed ? 0.15 : 0.35),
                  blurRadius: _pressed ? 8 : 22,
                  offset: Offset(0, _pressed ? 2 : 8),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: ScaleTransition(
                  scale: Tween(begin: 0.85, end: 1.0).animate(anim),
                  child: child,
                ),
              ),
              child: content,
            ),
          ),
        ),
      ),
    );
  }
}

class _CardNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = PaymentValidators.digitsOnly(newValue.text);
    final max = PaymentValidators.maxCardDigits(digits);
    if (digits.length > max) digits = digits.substring(0, max);
    final groups = PaymentValidators.isAmex(digits) ? [4, 6, 5] : [4, 4, 4, 4, 3];
    final b = StringBuffer();
    var i = 0;
    for (final g in groups) {
      if (i >= digits.length) break;
      if (b.isNotEmpty) b.write(' ');
      final end = (i + g).clamp(0, digits.length);
      b.write(digits.substring(i, end));
      i = end;
    }
    final text = b.toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

class _ExpiryFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var d = PaymentValidators.digitsOnly(newValue.text);
    if (d.length > 4) d = d.substring(0, 4);
    final deleting = newValue.text.length < oldValue.text.length;
    String text;
    if (d.length >= 3) {
      text = '${d.substring(0, 2)}/${d.substring(2)}';
    } else if (d.length == 2 && !deleting) {
      text = '$d/';
    } else {
      text = d;
    }
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
