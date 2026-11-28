/// Compares scalars by value and lists recursively, in element order.
///
/// Generated models use this to compare nullable and nested list fields without
/// adding a collection dependency. Lists are expected to be acyclic.
bool tomgEquals(Object? a, Object? b) {
  if (identical(a, b)) return true;
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!tomgEquals(a[i], b[i])) return false;
    }
    return true;
  }
  return a == b;
}

/// Hashes scalars by value and acyclic lists recursively, in element order.
///
/// Values equal according to [tomgEquals] have equal hashes.
int tomgHash(Object? value) =>
    value is List ? Object.hashAll(value.map(tomgHash)) : value.hashCode;
