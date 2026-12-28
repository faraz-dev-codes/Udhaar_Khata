
import 'dart:async';
import 'package:udhaar_khata/features/ledger/data/repositories/ledger_repository_impl.dart';
import 'package:udhaar_khata/features/ledger/domain/repositories/ledger_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:udhaar_khata/core/database/app_database.dart' hide Customer;
import 'package:udhaar_khata/features/customers/data/repositories/customer_repository_impl.dart';
import 'package:udhaar_khata/features/customers/domain/repositories/customer_repository.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase();

  ref.onDispose(() {
    unawaited(database.close());
  });

  return database;
});

final customerRepositoryProvider = Provider<CustomerRepository>((ref) {
  final database = ref.watch(appDatabaseProvider);

  return CustomerRepositoryImpl(
    database: database,
  );
});

final ledgerRepositoryProvider = Provider<LedgerRepository>((ref) {
  final database = ref.watch(appDatabaseProvider);

  return LedgerRepositoryImpl(
    database: database,
  );
});