
class LedgerCorrection {
  final String id;
  final String transactionId;
  final int oldAmountPaisa;
  final int newAmountPaisa;
  final String reason;
  final DateTime correctedAt;
  final String correctedBy;
  final String syncStatus;

  const LedgerCorrection({
    required this.id,
    required this.transactionId,
    required this.oldAmountPaisa,
    required this.newAmountPaisa,
    required this.reason,
    required this.correctedAt,
    required this.correctedBy,
    this.syncStatus = 'PENDING_SYNC',
  });
}

