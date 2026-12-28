import '../entities/ledger_correction.dart';

abstract class CorrectionRepository {
  Future<void> correctTransaction({
    required String transactionId,
    required String ownerUid,
    required int newAmountPaisa,
    required String reason,
    required String correctedBy,
  });

  Future<List<LedgerCorrection>> getCorrections(
      String transactionId,
      String ownerUid,
      );
}