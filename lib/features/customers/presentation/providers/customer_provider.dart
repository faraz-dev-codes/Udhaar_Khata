
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:udhaar_khata/core/database/database_provider.dart';
import 'package:udhaar_khata/features/customers/domain/entities/customer.dart';

final customersProvider =
StreamProvider.family<List<Customer>, String>((ref, ownerUid) {
  final repository = ref.watch(customerRepositoryProvider);

  return repository.watchCustomers(ownerUid);
});
