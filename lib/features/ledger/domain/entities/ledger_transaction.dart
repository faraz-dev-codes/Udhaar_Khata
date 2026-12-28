

enum TransactionType {
  creditGiven,
  paymentReceived,
}

class LedgerTransaction {
  final String id;
  final String ownerUid;
  final String customerId;
  final TransactionType type;
  final int amountPaisa;
  final String? description;
  final DateTime occurredAt;
  final DateTime createdAt;
  final String createdBy;
  final String syncStatus;

  const LedgerTransaction({
    required this.id,
    required this.ownerUid,
    required this.customerId,
    required this.type,
    required this.amountPaisa,
    this.description,
    required this.occurredAt,
    required this.createdAt,
    required this.createdBy,
    this.syncStatus = 'PENDING_SYNC',
  });
}
