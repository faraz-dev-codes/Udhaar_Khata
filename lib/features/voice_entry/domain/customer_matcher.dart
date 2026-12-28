import 'package:udhaar_khata/features/customers/domain/entities/customer.dart';

/// Works with Urdu and English names. Customer names never leave the phone.
String normalizeName(String value) => value
    .toLowerCase()
    .replaceAll('ي', 'ی')
    .replaceAll('ك', 'ک')
    .replaceAll(RegExp(r'[^\p{L}\p{N}]', unicode: true), '');

({List<Customer> exact, List<Customer> similar}) matchCustomers(
    List<String> spokenNames,
    List<Customer> customers,
    ) {
  final targets =
  spokenNames.map(normalizeName).where((n) => n.isNotEmpty).toSet();
  final exact = <Customer>[];
  final similar = <Customer>[];

  for (final customer in customers) {
    final name = normalizeName(customer.name);
    if (name.isEmpty) continue;

    if (targets.contains(name)) {
      exact.add(customer);
    } else if (targets.any(
          (t) =>
      (t.length >= 3 &&
          name.length >= 3 &&
          (name.contains(t) || t.contains(name))) ||
          (t.length >= 4 && _distance(name, t) <= 1),
    )) {
      similar.add(customer);
    }
  }
  return (exact: exact, similar: similar);
}

/// Number of single-letter changes needed to turn [a] into [b].
int _distance(String a, String b) {
  var previous = List<int>.generate(b.length + 1, (i) => i);
  for (var i = 0; i < a.length; i++) {
    final current = List<int>.filled(b.length + 1, i + 1);
    for (var j = 0; j < b.length; j++) {
      final options = [
        current[j] + 1,
        previous[j + 1] + 1,
        previous[j] + (a[i] == b[j] ? 0 : 1),
      ]..sort();
      current[j + 1] = options.first;
    }
    previous = current;
  }
  return previous.last;
}