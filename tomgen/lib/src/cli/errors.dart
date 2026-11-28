/// An actionable error caused by invalid input or an unsafe CLI operation.
final class TomgenException implements Exception {
  /// Creates an error with an actionable [message].
  const TomgenException(this.message);

  /// Explanation of the invalid input or unsafe operation.
  final String message;

  /// Returns the actionable error message.
  @override
  String toString() => message;
}
