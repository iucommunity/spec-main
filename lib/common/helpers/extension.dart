extension DoubleExtension on double {
  String toReadableString() {
    return this == toInt() ? toInt().toString() : toStringAsFixed(2);
  }
}
