
class DailySummary {
  final int totalCreditPaisa;
  final int totalPaymentsPaisa;
  final int totalTransactions;

  const DailySummary({
    required this.totalCreditPaisa,
    required this.totalPaymentsPaisa,
    required this.totalTransactions,
  });

  int get dailyNetPaisa =>
      totalCreditPaisa - totalPaymentsPaisa;

  int get outstandingPaisa =>
      dailyNetPaisa > 0 ? dailyNetPaisa : 0;

  int get advancePaisa =>
      dailyNetPaisa < 0 ? -dailyNetPaisa : 0;
}
