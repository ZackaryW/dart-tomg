final _referencePattern = RegExp(
  r'^\$\??([A-Za-z_][A-Za-z0-9_]*)(?:=(.*))?$',
  dotAll: true,
);

/// Parses a complete build-time or compile-time reference, including its literal default.
({String variable, String? fallback})? parseEnvironmentReference(String text) {
  final match = _referencePattern.firstMatch(text);
  if (match == null) return null;
  return (variable: match.group(1)!, fallback: match.group(2));
}

/// Converts a supplied default for a Dart compile-time environment constructor.
Object? parseCompileTimeDefault(String text, String? scalarType) =>
    switch (scalarType) {
      'String' => text,
      'int' => int.tryParse(text, radix: 10),
      'bool' => bool.tryParse(text),
      _ => null,
    };
