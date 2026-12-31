extension DoubleExt on double {
  String toPercentString() => '${(this * 100).toStringAsFixed(2)}%';
}
