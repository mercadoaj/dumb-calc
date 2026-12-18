import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'calculator_engine.dart';
import 'theme.dart';
import 'widgets/calc_button.dart';
import 'widgets/paywall_sheet.dart';

void main() {
  runApp(const CalculatorApp());
}

class CalculatorApp extends StatelessWidget {
  const CalculatorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Calculator',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const CalculatorPage(),
    );
  }
}

class CalculatorPage extends StatefulWidget {
  const CalculatorPage({super.key});

  @override
  State<CalculatorPage> createState() => _CalculatorPageState();
}

class _CalculatorPageState extends State<CalculatorPage> {
  final _engine = CalculatorEngine();
  final _focus = FocusNode(debugLabel: 'calculator-keys');
  bool _paywallOpen = false;

  @override
  void dispose() {
    _engine.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _onEquals() async {
    if (_paywallOpen || !_engine.canEvaluate || _engine.hasResult) return;
    _paywallOpen = true;
    final paid = await showPaywall(
      context,
      expression: _engine.pendingExpression,
    );
    _paywallOpen = false;
    if (!mounted) return;
    if (paid) _engine.reveal();
    _focus.requestFocus();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final ch = event.character;
    if (ch != null && ch.length == 1 && '0123456789'.contains(ch)) {
      _engine.inputDigit(ch);
    } else if (ch == '.' || ch == ',') {
      _engine.inputDecimal();
    } else if (ch == '+') {
      _engine.inputOperator(Operator.add);
    } else if (ch == '-') {
      _engine.inputOperator(Operator.subtract);
    } else if (ch == '*' || ch == 'x') {
      _engine.inputOperator(Operator.multiply);
    } else if (ch == '/') {
      _engine.inputOperator(Operator.divide);
    } else if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter ||
        ch == '=') {
      _onEquals();
    } else if (key == LogicalKeyboardKey.backspace) {
      _engine.backspace();
    } else if (key == LogicalKeyboardKey.escape ||
        key == LogicalKeyboardKey.delete) {
      _engine.clear();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: _focus,
      autofocus: true,
      onKeyEvent: _onKey,
      child: Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -0.9),
              radius: 1.3,
              colors: [Palette.backgroundLift, Palette.background],
            ),
          ),
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  child: ListenableBuilder(
                    listenable: _engine,
                    builder: (context, _) => Column(
                      children: [
                        const _Brand(),
                        Expanded(child: _Display(engine: _engine)),
                        const SizedBox(height: 12),
                        Expanded(flex: 2, child: _Keypad(
                          engine: _engine,
                          onEquals: _onEquals,
                        )),
                      ],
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

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              gradient: Palette.goldGradient,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            'CALCULATOR',
            style: inter(
              size: 12,
              weight: 600,
              letterSpacing: 2.4,
              color: Palette.textMuted,
              features: const [],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                const Icon(Icons.lock_outline_rounded,
                    size: 14, color: Palette.textFaint),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Results unlock with =',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: inter(
                        size: 12, color: Palette.textFaint, features: const []),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Display extends StatelessWidget {
  const _Display({required this.engine});

  final CalculatorEngine engine;

  @override
  Widget build(BuildContext context) {
    final secondary = engine.secondaryLine;
    final primary = engine.primaryLine;
    return Semantics(
      liveRegion: true,
      label: 'Display $primary',
      child: Align(
        alignment: Alignment.bottomRight,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              SizedBox(
                height: 28,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    secondary.isEmpty ? ' ' : secondary,
                    key: const Key('secondary-display'),
                    style: inter(size: 20, color: Palette.textMuted),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  switchInCurve: Curves.easeOutCubic,
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: SlideTransition(
                      position: Tween(
                        begin: const Offset(0, 0.15),
                        end: Offset.zero,
                      ).animate(anim),
                      child: child,
                    ),
                  ),
                  layoutBuilder: (current, previous) => Stack(
                    alignment: Alignment.centerRight,
                    children: [...previous, ?current],
                  ),
                  child: Text(
                    primary,
                    key: engine.hasResult
                        ? const Key('result-display')
                        : const Key('main-display'),
                    maxLines: 1,
                    style: inter(
                      size: 76,
                      weight: engine.hasResult ? 600 : 300,
                      letterSpacing: -2,
                      color: engine.hasResult ? Palette.gold : Palette.text,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Keypad extends StatelessWidget {
  const _Keypad({required this.engine, required this.onEquals});

  final CalculatorEngine engine;
  final VoidCallback onEquals;

  static const double gap = 12;

  @override
  Widget build(BuildContext context) {
    Widget digit(String d) => CalcButton(
          label: d,
          kind: KeyKind.digit,
          onPressed: () => engine.inputDigit(d),
        );
    Widget op(Operator o, String name) => CalcButton(
          label: o.symbol,
          semanticLabel: name,
          kind: KeyKind.operator,
          onPressed: () => engine.inputOperator(o),
        );

    Widget row(List<(int, Widget)> cells) => Expanded(
          child: LayoutBuilder(
            builder: (context, c) {
              final unit = (c.maxWidth - 3 * gap) / 4;
              return Row(
                children: [
                  for (var i = 0; i < cells.length; i++) ...[
                    if (i > 0) const SizedBox(width: gap),
                    SizedBox(
                      width: unit * cells[i].$1 + gap * (cells[i].$1 - 1),
                      child: cells[i].$2,
                    ),
                  ],
                ],
              );
            },
          ),
        );

    return Column(
      children: [
        row([
          (
            2,
            CalcButton(
              label: 'C',
              semanticLabel: 'Clear',
              kind: KeyKind.function,
              onPressed: engine.clear,
            ),
          ),
          (
            1,
            CalcButton(
              label: '⌫',
              semanticLabel: 'Backspace',
              icon: Icons.backspace_outlined,
              kind: KeyKind.function,
              onPressed: engine.backspace,
            ),
          ),
          (1, op(Operator.divide, 'Divide')),
        ]),
        const SizedBox(height: gap),
        row([
          (1, digit('7')),
          (1, digit('8')),
          (1, digit('9')),
          (1, op(Operator.multiply, 'Multiply')),
        ]),
        const SizedBox(height: gap),
        row([
          (1, digit('4')),
          (1, digit('5')),
          (1, digit('6')),
          (1, op(Operator.subtract, 'Subtract')),
        ]),
        const SizedBox(height: gap),
        row([
          (1, digit('1')),
          (1, digit('2')),
          (1, digit('3')),
          (1, op(Operator.add, 'Add')),
        ]),
        const SizedBox(height: gap),
        row([
          (2, digit('0')),
          (
            1,
            CalcButton(
              label: '.',
              semanticLabel: 'Decimal point',
              kind: KeyKind.digit,
              onPressed: engine.inputDecimal,
            ),
          ),
          (
            1,
            CalcButton(
              label: '=',
              semanticLabel: 'Equals',
              kind: KeyKind.equals,
              onPressed: onEquals,
            ),
          ),
        ]),
      ],
    );
  }
}
