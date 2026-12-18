# Premium Calculator

A refined dark calculator built with Flutter (web-first). Digits, `+ − × ÷`, decimal, backspace and clear all work offline with no storage of any kind.

Tapping **=** opens a mock paywall: pay by credit card to reveal the result. It is a UI demo only:

- Card number (Luhn-checked, brand detected), expiry (MM/YY, not in the past), CVC and name are validated client-side.
- No payment is processed and card details are never stored, logged or sent anywhere; the form state is discarded when the sheet closes.
- Try the test card `4242 4242 4242 4242`, any future expiry, any 3-digit CVC.

Keyboard works too: digits, `. + - * /`, Enter or `=` to evaluate, Backspace, Esc to clear.

<<<<<<< HEAD
## Clone

```bash
git clone https://github.com/mercadoaj/dumb-calc.git
```

=======
## Android phone

On a computer with Flutter and the Android SDK installed:

1. On the phone: **Settings → Developer options → USB debugging** (on).
2. Plug in USB (or use wireless debugging), accept the trust prompt.
3. Confirm the device shows up:

```bash
flutter devices
```

4. Then:

```bash
git clone https://github.com/mercadoaj/dumb-calc.git
cd dumb-calc
flutter pub get
flutter run
```

If multiple devices are listed, pick the phone with `flutter run -d <deviceId>`.

>>>>>>> flutter-src/main
## Run

```bash
flutter pub get
flutter run -d chrome        # dev
flutter analyze && flutter test
tool/build_web.sh            # release build -> build/web, copied to public/
```

`public/` holds the committed release bundle used for hosting.

## Structure

- `lib/calculator_engine.dart` – pure in-memory arithmetic (operator precedence, divide-by-zero)
- `lib/payment_validators.dart` – mock card validation
- `lib/widgets/calc_button.dart` – animated keys; `lib/widgets/paywall_sheet.dart` – paywall bottom sheet
- `lib/theme.dart` – palette and typography (bundled Inter font, SIL OFL)
