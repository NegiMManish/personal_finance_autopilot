/// AmountText — formats monetary amounts consistently.
library amount_text;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class AmountText extends StatelessWidget {
  const AmountText({
    super.key,
    required this.amountMinorUnits,
    required this.currency,
    this.style,
    this.showSign = false,
  });

  final int amountMinorUnits;
  final String currency;
  final TextStyle? style;
  final bool showSign;

  @override
  Widget build(BuildContext context) {
    final major = amountMinorUnits / 100.0;
    final fmt = NumberFormat.currency(
      symbol: _symbol(currency),
      decimalDigits: 2,
    );
    final text = showSign && amountMinorUnits > 0
        ? '+${fmt.format(major)}'
        : fmt.format(major);
    return Text(text, style: style);
  }

  String _symbol(String code) {
    switch (code.toUpperCase()) {
      case 'INR': return '₹';
      case 'USD': return '\$';
      case 'EUR': return '€';
      case 'GBP': return '£';
      default: return code;
    }
  }
}
