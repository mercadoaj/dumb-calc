import 'package:flutter/foundation.dart';

enum Operator {
  add('+'),
  subtract('−'),
  multiply('×'),
  divide('÷');

  const Operator(this.symbol);
  final String symbol;

  static Operator? fromSymbol(String s) {
    for (final op in Operator.values) {
      if (op.symbol == s) return op;
    }
    return null;
  }
}

/// Pure in-memory calculator state. Nothing here is persisted anywhere.
class CalculatorEngine extends ChangeNotifier {
  static const int maxDigits = 12;

  final List<double> _operands = [];
  final List<Operator> _operators = [];
  String _entry = '';
  String? _result;
  String? _resultExpression;

  /// The number currently being typed ('' when none).
  String get entry => _entry;

  /// The finished result, only set after [reveal] has been called.
  String? get result => _result;

  bool get hasResult => _result != null;

  /// Expression typed so far, e.g. `12 × 3 +`.
  String get expression {
    final b = StringBuffer();
    for (var i = 0; i < _operators.length; i++) {
      b
        ..write(_format(_operands[i]))
        ..write(' ${_operators[i].symbol} ');
    }
    if (_entry.isNotEmpty) b.write(_entry);
    return b.toString().trim();
  }

  /// Text for the small line above the main display.
  String get secondaryLine =>
      hasResult ? '${_resultExpression ?? ''} =' : expression;

  /// Text for the large main display.
  String get primaryLine {
    if (hasResult) return _result!;
    if (_entry.isNotEmpty) return _entry;
    if (_operands.isNotEmpty) return _format(_operands.last);
    return '0';
  }

  bool get canEvaluate => _entry.isNotEmpty || _operands.isNotEmpty;

  /// The expression that would be evaluated, without a dangling operator.
  String get pendingExpression {
    final ops = List<Operator>.of(_operators);
    final vals = List<double>.of(_operands);
    if (_entry.isNotEmpty) {
      vals.add(double.parse(_entry));
    } else if (ops.isNotEmpty) {
      ops.removeLast();
    }
    final b = StringBuffer();
    for (var i = 0; i < vals.length; i++) {
      b.write(_format(vals[i]));
      if (i < ops.length) b.write(' ${ops[i].symbol} ');
    }
    return b.toString();
  }

  void inputDigit(String digit) {
    assert(digit.length == 1 && '0123456789'.contains(digit));
    _startFreshIfFinished();
    if (_entry == '0') {
      _entry = digit;
    } else if (_digitCount(_entry) < maxDigits) {
      _entry += digit;
    }
    notifyListeners();
  }

  void inputDecimal() {
    _startFreshIfFinished();
    if (_entry.contains('.')) return;
    _entry = _entry.isEmpty ? '0.' : '$_entry.';
    notifyListeners();
  }

  void inputOperator(Operator op) {
    if (hasResult) {
      final carried = double.tryParse(_result!);
      _clearAll();
      if (carried == null) return;
      _operands.add(carried);
      _operators.add(op);
      notifyListeners();
      return;
    }
    if (_entry.isNotEmpty) {
      _operands.add(double.parse(_entry));
      _operators.add(op);
      _entry = '';
    } else if (_operators.isNotEmpty) {
      _operators[_operators.length - 1] = op;
    } else {
      return;
    }
    notifyListeners();
  }

  void backspace() {
    if (hasResult) return;
    if (_entry.isNotEmpty) {
      _entry = _entry.substring(0, _entry.length - 1);
      if (_entry == '0' || _entry == '-') _entry = '';
    } else if (_operators.isNotEmpty) {
      _operators.removeLast();
      _entry = _trimNumber(_operands.removeLast());
    }
    notifyListeners();
  }

  void clear() {
    _clearAll();
    notifyListeners();
  }

  /// Evaluates the pending expression and shows the result.
  /// Called only after the (mock) paywall has been completed.
  void reveal() {
    if (!canEvaluate || hasResult) return;
    final expr = pendingExpression;
    final vals = List<double>.of(_operands);
    final ops = List<Operator>.of(_operators);
    if (_entry.isNotEmpty) {
      vals.add(double.parse(_entry));
    } else if (ops.isNotEmpty) {
      ops.removeLast();
    }
    final value = evaluate(vals, ops);
    _resultExpression = expr;
    _result = value == null ? 'Error' : _format(value);
    notifyListeners();
  }

  /// Evaluates with normal operator precedence. Returns null on divide by zero.
  @visibleForTesting
  static double? evaluate(List<double> values, List<Operator> ops) {
    if (values.isEmpty) return 0;
    final v = List<double>.of(values);
    final o = List<Operator>.of(ops);
    for (var i = 0; i < o.length;) {
      if (o[i] == Operator.multiply || o[i] == Operator.divide) {
        if (o[i] == Operator.divide && v[i + 1] == 0) return null;
        v[i] = o[i] == Operator.multiply ? v[i] * v[i + 1] : v[i] / v[i + 1];
        v.removeAt(i + 1);
        o.removeAt(i);
      } else {
        i++;
      }
    }
    var total = v.first;
    for (var i = 0; i < o.length; i++) {
      total = o[i] == Operator.add ? total + v[i + 1] : total - v[i + 1];
    }
    return total;
  }

  void _startFreshIfFinished() {
    if (hasResult) _clearAll();
  }

  void _clearAll() {
    _operands.clear();
    _operators.clear();
    _entry = '';
    _result = null;
    _resultExpression = null;
  }

  static int _digitCount(String s) => s.replaceAll(RegExp(r'[^0-9]'), '').length;

  static String _trimNumber(double v) => _format(v);

  static String _format(double v) {
    if (v.isNaN || v.isInfinite) return 'Error';
    if (v == v.truncateToDouble() && v.abs() < 1e15) {
      return v.toInt().toString();
    }
    var s = v.toStringAsPrecision(12);
    if (s.contains('e')) return v.toStringAsExponential(6);
    if (s.contains('.')) {
      s = s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
    }
    return s;
  }
}
