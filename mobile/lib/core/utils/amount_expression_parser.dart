import 'dart:math' as math;

/// Represents the status and evaluation result of an amount expression.
class AmountCalculationResult {
  final double? value;
  final bool isValid;
  final bool isIncomplete;
  final String? errorMessage;
  final String originalExpression;
  final String normalizedExpression;

  const AmountCalculationResult({
    required this.value,
    required this.isValid,
    required this.isIncomplete,
    this.errorMessage,
    required this.originalExpression,
    required this.normalizedExpression,
  });

  /// True if the expression evaluated to a positive, non-zero amount.
  bool get isPositiveAmount => isValid && value != null && value! > 0;

  @override
  String toString() =>
      'AmountCalculationResult(value: $value, isValid: $isValid, isIncomplete: $isIncomplete, error: $errorMessage)';
}

/// Token types for mathematical expression parsing.
enum _TokenType {
  number,
  plus,
  minus,
  multiply,
  divide,
  percent,
  leftParen,
  rightParen,
  eof,
}

class _Token {
  final _TokenType type;
  final double? numberValue;
  final String text;
  final int position;

  const _Token(this.type, this.text, this.position, {this.numberValue});

  @override
  String toString() => 'Token($type, "$text")';
}

/// Robust, zero-dependency arithmetic expression evaluator for amount text fields.
/// Supports standard PEMDAS precedence (+, -, *, /, ×, ÷, %, parens),
/// unary negatives, percentage addition/deduction, and thousand-separator stripping.
class AmountExpressionParser {
  /// Set of characters that indicate mathematical operators or structure.
  static final RegExp _mathOperatorPattern =
      RegExp(r'[\+\-\*\/\×\÷\%\(\)\:\x\X]');

  /// Checks if a string contains any mathematical operators.
  static bool isMathExpression(String? input) {
    if (input == null || input.trim().isEmpty) return false;
    // Strip trailing equals if any
    final cleaned = input.replaceAll('=', '').trim();
    if (cleaned.isEmpty) return false;

    // If it starts with a plus/minus followed only by digits and dots, it's just a signed number
    final isSignedNumber = RegExp(r'^[+-]?\s*[\d,]+(\.\d+)?$').hasMatch(cleaned);
    if (isSignedNumber) {
      // It's just a normal number, not a compound expression
      return false;
    }

    return _mathOperatorPattern.hasMatch(cleaned);
  }

  /// Evaluates an arithmetic expression and returns the double result, or null if invalid.
  static double? tryEvaluate(String? input) {
    final result = analyze(input);
    return result.isValid ? result.value : null;
  }

  /// Analyzes an expression, returning detailed result with status, validity, and errors.
  static AmountCalculationResult analyze(String? input) {
    if (input == null || input.trim().isEmpty) {
      return const AmountCalculationResult(
        value: null,
        isValid: false,
        isIncomplete: false,
        originalExpression: '',
        normalizedExpression: '',
      );
    }

    final original = input.trim();
    // Strip optional trailing '=' that users frequently type to trigger calculation
    String cleaned = original;
    if (cleaned.endsWith('=')) {
      cleaned = cleaned.substring(0, cleaned.length - 1).trim();
    }

    // Normalize unicode and alternate multiply/divide symbols
    cleaned = cleaned
        .replaceAll('×', '*')
        .replaceAll('÷', '/')
        .replaceAll(':', '/')
        .replaceAll(RegExp(r'\s+'), ' ');

    // Normalize letter 'x' or 'X' to '*' when used as multiplication between numbers or parens
    cleaned = cleaned.replaceAllMapped(
      RegExp(r'([\d\)\%])\s*[xX]\s*([\d\(\+\-])'),
      (m) => '${m[1]} * ${m[2]}',
    );

    // Remove thousand-separator commas
    cleaned = cleaned.replaceAll(',', '');

    if (cleaned.isEmpty) {
      return AmountCalculationResult(
        value: null,
        isValid: false,
        isIncomplete: false,
        originalExpression: original,
        normalizedExpression: '',
      );
    }

    // Check if the expression is visibly incomplete (e.g. ends with operator or unclosed paren)
    final trailingOperator = RegExp(r'[\+\-\*\/\(]\s*$');
    final isIncomplete = trailingOperator.hasMatch(cleaned);

    try {
      final tokens = _tokenize(cleaned);
      if (tokens.isEmpty || (tokens.length == 1 && tokens.first.type == _TokenType.eof)) {
        return AmountCalculationResult(
          value: null,
          isValid: false,
          isIncomplete: false,
          originalExpression: original,
          normalizedExpression: cleaned,
        );
      }

      final parser = _Parser(tokens);
      final value = parser.parse();

      if (value.isNaN || value.isInfinite) {
        return AmountCalculationResult(
          value: null,
          isValid: false,
          isIncomplete: false,
          errorMessage: 'Cannot divide by zero',
          originalExpression: original,
          normalizedExpression: cleaned,
        );
      }

      return AmountCalculationResult(
        value: value,
        isValid: true,
        isIncomplete: false,
        originalExpression: original,
        normalizedExpression: cleaned,
      );
    } catch (e) {
      return AmountCalculationResult(
        value: null,
        isValid: false,
        isIncomplete: isIncomplete,
        errorMessage: isIncomplete ? 'Incomplete expression' : e.toString().replaceAll('Exception: ', ''),
        originalExpression: original,
        normalizedExpression: cleaned,
      );
    }
  }

  /// Formats the calculated amount cleanly according to currency rules.
  static String formatAmount(double value, {bool isZeroDecimal = false}) {
    if (isZeroDecimal || value % 1 == 0) {
      return value.round().toString();
    } else {
      // Limit to 2 decimals, trim trailing zeros after dot if applicable
      final str = value.toStringAsFixed(2);
      if (str.endsWith('.00')) {
        return str.substring(0, str.length - 3);
      }
      return str;
    }
  }

  /// Formats the result with thousands separators and optional currency symbol.
  static String formatDisplay(double value, {String? currencySymbol, bool isZeroDecimal = false}) {
    final numStr = formatAmount(value, isZeroDecimal: isZeroDecimal);
    final parts = numStr.split('.');
    final intPart = parts[0];
    final decPart = parts.length > 1 ? '.${parts[1]}' : '';

    final buffer = StringBuffer();
    final len = intPart.length;
    for (int i = 0; i < len; i++) {
      if (i > 0 && (len - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(intPart[i]);
    }

    final formattedNum = '${buffer.toString()}$decPart';
    if (currencySymbol != null && currencySymbol.isNotEmpty) {
      return '$currencySymbol $formattedNum';
    }
    return formattedNum;
  }

  /// Tokenizes the arithmetic expression string.
  static List<_Token> _tokenize(String text) {
    final tokens = <_Token>[];
    int i = 0;
    final len = text.length;

    while (i < len) {
      final ch = text[i];

      if (ch == ' ' || ch == '\t' || ch == '\r' || ch == '\n') {
        i++;
        continue;
      }

      if (ch == '+') {
        tokens.add(_Token(_TokenType.plus, '+', i));
        i++;
      } else if (ch == '-') {
        tokens.add(_Token(_TokenType.minus, '-', i));
        i++;
      } else if (ch == '*') {
        tokens.add(_Token(_TokenType.multiply, '*', i));
        i++;
      } else if (ch == '/') {
        tokens.add(_Token(_TokenType.divide, '/', i));
        i++;
      } else if (ch == '%') {
        tokens.add(_Token(_TokenType.percent, '%', i));
        i++;
      } else if (ch == '(') {
        tokens.add(_Token(_TokenType.leftParen, '(', i));
        i++;
      } else if (ch == ')') {
        tokens.add(_Token(_TokenType.rightParen, ')', i));
        i++;
      } else if (_isDigit(ch) || ch == '.') {
        final start = i;
        bool hasDot = ch == '.';
        i++;
        while (i < len) {
          final nextCh = text[i];
          if (_isDigit(nextCh)) {
            i++;
          } else if (nextCh == '.' && !hasDot) {
            hasDot = true;
            i++;
          } else {
            break;
          }
        }
        final numStr = text.substring(start, i);
        final val = double.tryParse(numStr);
        if (val == null) {
          throw Exception('Invalid number format: $numStr');
        }
        tokens.add(_Token(_TokenType.number, numStr, start, numberValue: val));
      } else {
        throw Exception('Unexpected character: $ch');
      }
    }

    tokens.add(_Token(_TokenType.eof, '', len));
    return tokens;
  }

  static bool _isDigit(String s) {
    final code = s.codeUnitAt(0);
    return code >= 48 && code <= 57;
  }
}

/// Recursive descent parser implementing PEMDAS precedence.
class _Parser {
  final List<_Token> _tokens;
  int _current = 0;

  _Parser(this._tokens);

  _Token get _peek => _tokens[_current];
  _Token get _previous => _tokens[_current - 1];
  bool get _isAtEnd => _peek.type == _TokenType.eof;

  _Token _advance() {
    if (!_isAtEnd) _current++;
    return _previous;
  }

  bool _match(_TokenType type) {
    if (_check(type)) {
      _advance();
      return true;
    }
    return false;
  }

  bool _check(_TokenType type) {
    if (_isAtEnd) return false;
    return _peek.type == type;
  }

  /// Entry point: parses an entire expression.
  double parse() {
    final result = _expression();
    if (!_isAtEnd) {
      throw Exception('Unexpected token: "${_peek.text}" at position ${_peek.position}');
    }
    return result;
  }

  /// expression := term (('+' | '-') term)*
  /// Handles percentage operations like:
  /// - 50000 + 10% => 50000 + (50000 * 0.10) = 55000
  /// - 50000 - 20% => 50000 - (50000 * 0.20) = 40000
  double _expression() {
    double result = _term();

    while (_check(_TokenType.plus) || _check(_TokenType.minus)) {
      final op = _advance();
      final rightIsPercent = _peekIsPercentageTerm();
      final right = _term();

      if (op.type == _TokenType.plus) {
        if (rightIsPercent) {
          // A + B% => A + (A * (B / 100))
          result += (result * right);
        } else {
          result += right;
        }
      } else {
        if (rightIsPercent) {
          // A - B% => A - (A * (B / 100))
          result -= (result * right);
        } else {
          result -= right;
        }
      }
    }

    return result;
  }

  bool _peekIsPercentageTerm() {
    // Look ahead to check if the next operand ends with a %
    int lookahead = _current;
    if (lookahead < _tokens.length &&
        (_tokens[lookahead].type == _TokenType.plus || _tokens[lookahead].type == _TokenType.minus)) {
      lookahead++;
    }
    if (lookahead < _tokens.length && _tokens[lookahead].type == _TokenType.number) {
      lookahead++;
      if (lookahead < _tokens.length && _tokens[lookahead].type == _TokenType.percent) {
        return true;
      }
    }
    return false;
  }

  /// term := factor (('*' | '/') factor)*
  double _term() {
    double result = _factor();

    while (_check(_TokenType.multiply) || _check(_TokenType.divide)) {
      final op = _advance();
      final right = _factor();

      if (op.type == _TokenType.multiply) {
        result *= right;
      } else {
        if (right == 0) {
          throw Exception('Cannot divide by zero');
        }
        result /= right;
      }
    }

    return result;
  }

  /// factor := unary ('%')*
  double _factor() {
    double val = _unary();

    while (_match(_TokenType.percent)) {
      // Standalone or multiplicative percent: e.g. 50% => 0.5
      val = val / 100.0;
    }

    return val;
  }

  /// unary := ('+' | '-') unary | primary
  double _unary() {
    if (_match(_TokenType.minus)) {
      return -_unary();
    }
    if (_match(_TokenType.plus)) {
      return _unary();
    }
    return _primary();
  }

  /// primary := NUMBER | '(' expression ')'
  double _primary() {
    if (_match(_TokenType.number)) {
      return _previous.numberValue ?? 0.0;
    }

    if (_match(_TokenType.leftParen)) {
      final expr = _expression();
      if (!_match(_TokenType.rightParen)) {
        throw Exception('Missing closing parenthesis ")"');
      }
      return expr;
    }

    if (_isAtEnd) {
      throw Exception('Incomplete expression: expected operand at end');
    }

    throw Exception('Unexpected token: "${_peek.text}" at position ${_peek.position}');
  }
}
