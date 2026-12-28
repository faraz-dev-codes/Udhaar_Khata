
import 'package:udhaar_khata/features/ledger/domain/entities/ledger_transaction.dart';
import 'package:udhaar_khata/features/ledger/domain/entities/ledger_correction.dart';

class CustomerStatement {
  final int openingBalancePaisa;
  final int totalCreditPaisa;
  final int totalPaymentsPaisa;
  final List<LedgerTransaction> transactions;
  final List<LedgerCorrection> corrections;

  const CustomerStatement({
    required this.openingBalancePaisa,
    required this.totalCreditPaisa,
    required this.totalPaymentsPaisa,
    required this.transactions,
    required this.corrections,
  });

  int get periodNetPaisa =>
      totalCreditPaisa - totalPaymentsPaisa;

  int get closingBalancePaisa =>
      openingBalancePaisa + periodNetPaisa;

  int get outstandingPaisa =>
      closingBalancePaisa > 0 ? closingBalancePaisa : 0;

  int get advancePaisa =>
      closingBalancePaisa < 0 ? -closingBalancePaisa : 0;
}
