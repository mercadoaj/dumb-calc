/// Basic client-side checks for the mock paywall form.
/// Nothing here contacts a server or keeps card details.
abstract final class PaymentValidators {
  static String digitsOnly(String s) => s.replaceAll(RegExp(r'\D'), '');

  static bool isAmex(String digits) =>
      digits.startsWith('34') || digits.startsWith('37');

  static String brand(String digits) {
    if (digits.startsWith('4')) return 'VISA';
    if (isAmex(digits)) return 'AMEX';
    final two = digits.length >= 2 ? int.tryParse(digits.substring(0, 2)) : null;
    final four = digits.length >= 4 ? int.tryParse(digits.substring(0, 4)) : null;
    if ((two != null && two >= 51 && two <= 55) ||
        (four != null && four >= 2221 && four <= 2720)) {
      return 'MASTERCARD';
    }
    return 'CARD';
  }

  static int maxCardDigits(String digits) => isAmex(digits) ? 15 : 19;

  static int cvcLength(String cardDigits) => isAmex(cardDigits) ? 4 : 3;

  static bool luhn(String digits) {
    var sum = 0;
    var alternate = false;
    for (var i = digits.length - 1; i >= 0; i--) {
      var n = int.parse(digits[i]);
      if (alternate) {
        n *= 2;
        if (n > 9) n -= 9;
      }
      sum += n;
      alternate = !alternate;
    }
    return sum % 10 == 0;
  }

  static String? name(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Enter the name on your card';
    if (v.length < 2) return 'Name looks too short';
    return null;
  }

  static String? cardNumber(String? value) {
    final d = digitsOnly(value ?? '');
    if (d.isEmpty) return 'Enter your card number';
    final minLen = isAmex(d) ? 15 : 13;
    if (d.length < minLen) return 'Card number is incomplete';
    if (!luhn(d)) return 'Check your card number';
    return null;
  }

  static String? expiry(String? value, {DateTime? now}) {
    final d = digitsOnly(value ?? '');
    if (d.isEmpty) return 'Required';
    if (d.length < 4) return 'Use MM/YY';
    final month = int.parse(d.substring(0, 2));
    final year = 2000 + int.parse(d.substring(2, 4));
    if (month < 1 || month > 12) return 'Invalid month';
    final today = now ?? DateTime.now();
    if (year < today.year || (year == today.year && month < today.month)) {
      return 'Card expired';
    }
    if (year > today.year + 20) return 'Invalid year';
    return null;
  }

  static String? cvc(String? value, String cardDigits) {
    final d = digitsOnly(value ?? '');
    if (d.isEmpty) return 'Required';
    if (d.length != cvcLength(cardDigits)) {
      return '${cvcLength(cardDigits)} digits';
    }
    return null;
  }
}
