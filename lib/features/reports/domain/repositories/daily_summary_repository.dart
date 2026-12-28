
import '../entities/daily_summary.dart';

abstract class DailySummaryRepository {
  Future<DailySummary> getDailySummary({
    required String ownerUid,
    required DateTime date,
  });
}
