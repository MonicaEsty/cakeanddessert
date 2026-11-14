String formatPrice(double price) {
  final value = price.toStringAsFixed(0);
  final result = StringBuffer();

  for (int i = 0; i < value.length; i++) {
    if (i > 0 && (value.length - i) % 3 == 0) {
      result.write('.');
    }

    result.write(value[i]);
  }

  return 'Rp$result';
}