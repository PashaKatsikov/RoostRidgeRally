/// Formats large idle-game numbers into compact strings (1.2K, 3.4M, ...).
String formatNum(num value) {
  final double v = value.toDouble();
  if (v.isNaN || v.isInfinite) return '0';
  final double abs = v.abs();
  if (abs < 1000) {
    // Show whole numbers below 1000.
    return v.truncateToDouble() == v ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
  }

  const List<String> suffixes = [
    '', 'K', 'M', 'B', 'T', 'Qa', 'Qi', 'Sx', 'Sp', 'Oc', 'No', 'Dc',
  ];
  int tier = 0;
  double scaled = abs;
  while (scaled >= 1000 && tier < suffixes.length - 1) {
    scaled /= 1000;
    tier++;
  }
  final String sign = v < 0 ? '-' : '';
  final String body = scaled >= 100
      ? scaled.toStringAsFixed(0)
      : scaled >= 10
          ? scaled.toStringAsFixed(1)
          : scaled.toStringAsFixed(2);
  return '$sign$body${suffixes[tier]}';
}
