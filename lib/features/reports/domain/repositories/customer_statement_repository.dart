
import '../entities/customer_statement.dart';

abstract class CustomerStatementRepository {
  Future<CustomerStatement> getCustomerStatement({
    required String customerId,
    required String ownerUid,
    required DateTime startDate,
    required DateTime endDate,
  });
}
