import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:premium_calculator/calculator_engine.dart';
import 'package:premium_calculator/main.dart';
import 'package:premium_calculator/payment_validators.dart';

Future<void> tapKey(WidgetTester tester, String label) async {
  await tester.tap(find.bySemanticsLabel(label));
  await tester.pump(const Duration(milliseconds: 50));
}

Future<void> pumpApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(900, 1600);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const CalculatorApp());
  await tester.pumpAndSettle();
}

void main() {
  group('engine', () {
    test('adds, respects precedence and formats decimals', () {
      final e = CalculatorEngine()
        ..inputDigit('2')
        ..inputOperator(Operator.add)
        ..inputDigit('3')
        ..inputOperator(Operator.multiply)
        ..inputDigit('4')
        ..reveal();
      expect(e.primaryLine, '14');

      e
        ..clear()
        ..inputDigit('1')
        ..inputOperator(Operator.divide)
        ..inputDigit('4')
        ..reveal();
      expect(e.primaryLine, '0.25');
    });

    test('divide by zero reports an error', () {
      final e = CalculatorEngine()
        ..inputDigit('5')
        ..inputOperator(Operator.divide)
        ..inputDigit('0')
        ..reveal();
      expect(e.primaryLine, 'Error');
    });

    test('decimal and backspace edge cases', () {
      final e = CalculatorEngine()
        ..inputDecimal()
        ..inputDecimal()
        ..inputDigit('5');
      expect(e.primaryLine, '0.5');
      e
        ..backspace()
        ..backspace();
      expect(e.primaryLine, '0');
    });
  });

  group('validators', () {
    test('card number uses length and Luhn', () {
      expect(PaymentValidators.cardNumber('4242 4242 4242 4242'), isNull);
      expect(PaymentValidators.cardNumber('4242 4242 4242 4241'), isNotNull);
      expect(PaymentValidators.cardNumber('4242'), isNotNull);
    });

    test('expiry rejects bad months and past dates', () {
      final now = DateTime(2026, 12, 17);
      expect(PaymentValidators.expiry('12/26', now: now), isNull);
      expect(PaymentValidators.expiry('11/26', now: now), isNotNull);
      expect(PaymentValidators.expiry('13/30', now: now), isNotNull);
    });

    test('cvc length depends on card type', () {
      expect(PaymentValidators.cvc('123', '4242424242424242'), isNull);
      expect(PaymentValidators.cvc('123', '378282246310005'), isNotNull);
      expect(PaymentValidators.cvc('1234', '378282246310005'), isNull);
    });
  });

  group('widgets', () {
    testWidgets('digits and operations update the display', (tester) async {
      await pumpApp(tester);
      expect(find.text('0'), findsWidgets);

      await tapKey(tester, '1');
      await tapKey(tester, '2');
      await tapKey(tester, 'Add');
      await tapKey(tester, '3');

      expect(tester.widget<Text>(find.byKey(const Key('main-display'))).data, '3');
      expect(
        tester.widget<Text>(find.byKey(const Key('secondary-display'))).data,
        '12 + 3',
      );

      await tapKey(tester, 'Clear');
      expect(tester.widget<Text>(find.byKey(const Key('main-display'))).data, '0');
    });

    testWidgets('equals opens the paywall and hides the result until paid',
        (tester) async {
      await pumpApp(tester);
      await tapKey(tester, '7');
      await tapKey(tester, 'Multiply');
      await tapKey(tester, '6');
      await tapKey(tester, 'Equals');
      await tester.pumpAndSettle();

      expect(find.text('Unlock your result'), findsOneWidget);
      expect(find.text('Name on card'), findsOneWidget);
      expect(find.text('Card number'), findsOneWidget);
      expect(find.text('Expiry'), findsOneWidget);
      expect(find.text('CVC'), findsOneWidget);
      expect(find.byKey(const Key('result-display')), findsNothing);
      expect(find.text('42'), findsNothing);

      await tester.tap(find.text(r'Pay $0.99'));
      await tester.pumpAndSettle();
      expect(find.text('Enter the name on your card'), findsOneWidget);
      expect(find.text('Enter your card number'), findsOneWidget);
      expect(find.byKey(const Key('result-display')), findsNothing);
    });

    testWidgets('valid mock payment reveals the result', (tester) async {
      await pumpApp(tester);
      await tapKey(tester, '7');
      await tapKey(tester, 'Multiply');
      await tapKey(tester, '6');
      await tapKey(tester, 'Equals');
      await tester.pumpAndSettle();

      final fields = find.byType(EditableText);
      await tester.enterText(fields.at(0), 'Alex Morgan');
      await tester.enterText(fields.at(1), '4242424242424242');
      await tester.enterText(fields.at(2), '1234');
      await tester.enterText(fields.at(3), '123');
      await tester.pump();
      expect(find.text('4242 4242 4242 4242'), findsWidgets);

      await tester.tap(find.text(r'Pay $0.99'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 1500));
      await tester.pump(const Duration(milliseconds: 900));
      await tester.pumpAndSettle();

      expect(find.text('Unlock your result'), findsNothing);
      expect(
        tester.widget<Text>(find.byKey(const Key('result-display'))).data,
        '42',
      );
    });

    testWidgets('dismissing the paywall leaves the calculation intact',
        (tester) async {
      await pumpApp(tester);
      await tapKey(tester, '9');
      await tapKey(tester, 'Add');
      await tapKey(tester, '1');
      await tapKey(tester, 'Equals');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Not now'));
      await tester.pumpAndSettle();

      expect(find.text('Unlock your result'), findsNothing);
      expect(find.byKey(const Key('result-display')), findsNothing);
      expect(
        tester.widget<Text>(find.byKey(const Key('secondary-display'))).data,
        '9 + 1',
      );
    });
  });
}
