
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

// 1. Local shopkeeper profile
class LocalUsers extends Table {
  TextColumn get id => text()();
  TextColumn get firebaseUid => text()();
  TextColumn get shopName => text()();
  TextColumn get ownerName => text()();
  TextColumn get email => text()();
  TextColumn get phone => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

// 2. Customers
@TableIndex(name: 'customers_owner_idx', columns: {#ownerUid})
class Customers extends Table {
  TextColumn get id => text()();
  TextColumn get ownerUid => text()();
  TextColumn get name => text()();
  TextColumn get phone => text().nullable()();
  TextColumn get address => text().nullable()();
  TextColumn get notes => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get isDeleted =>
      boolean().withDefault(const Constant(false))();
  TextColumn get syncStatus =>
      text().withDefault(const Constant('PENDING_SYNC'))();

  @override
  Set<Column> get primaryKey => {id};
}

// 3. Credit and payment transactions
@TableIndex(name: 'transactions_customer_idx', columns: {#customerId})
class LedgerTransactions extends Table {
  TextColumn get id => text()();
  TextColumn get ownerUid => text()();

  TextColumn get customerId =>
      text().references(Customers, #id)();

  TextColumn get type => text()();

  // Amount is stored in paisa, not floating-point rupees.
  IntColumn get amountPaisa => integer()();

  TextColumn get description => text().nullable()();
  DateTimeColumn get occurredAt => dateTime()();
  DateTimeColumn get createdAt => dateTime()();
  TextColumn get createdBy => text()();

  TextColumn get syncStatus =>
      text().withDefault(const Constant('PENDING_SYNC'))();

  @override
  Set<Column> get primaryKey => {id};
}

// 4. Transaction correction history
class Corrections extends Table {
  TextColumn get id => text()();

  TextColumn get transactionId =>
      text().references(LedgerTransactions, #id)();

  IntColumn get oldAmountPaisa => integer()();
  IntColumn get newAmountPaisa => integer()();
  TextColumn get reason => text()();
  DateTimeColumn get correctedAt => dateTime()();
  TextColumn get correctedBy => text()();

  TextColumn get syncStatus =>
      text().withDefault(const Constant('PENDING_SYNC'))();

  @override
  Set<Column> get primaryKey => {id};
}

// 5. Pending synchronization jobs
class SyncQueue extends Table {
  TextColumn get id => text()();
  TextColumn get entityType => text()();
  TextColumn get entityId => text()();
  TextColumn get operation => text()();
  TextColumn get payloadJson => text()();

  DateTimeColumn get createdAt => dateTime()();

  IntColumn get attempts =>
      integer().withDefault(const Constant(0))();

  TextColumn get status =>
      text().withDefault(const Constant('PENDING'))();

  TextColumn get lastError => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

// 6. Successfully synchronized records
class SyncReceipts extends Table {
  TextColumn get id => text()();
  TextColumn get entityType => text()();
  TextColumn get entityId => text()();
  TextColumn get remoteDocumentId => text()();
  DateTimeColumn get syncedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

// 7. Application metadata
class AppMetadata extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {key};
}

// Main database
@DriftDatabase(
  tables: [
    LocalUsers,
    Customers,
    LedgerTransactions,
    Corrections,
    SyncQueue,
    SyncReceipts,
    AppMetadata,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase({QueryExecutor? executor})
      : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 1;
}

// Database connection
LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final directory = await getApplicationDocumentsDirectory();

    final file = File(
      p.join(directory.path, 'udhaar_khata.sqlite'),
    );

    return NativeDatabase.createInBackground(file);
  });
}

