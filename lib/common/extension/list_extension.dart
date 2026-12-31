extension ListExt<E> on List<E> {
  E? safeValue(int i) => (i >= 0 && i < length) ? this[i] : null;
}
