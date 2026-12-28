
import '../entities/customer.dart';

abstract class CustomerRepository {
  // Add a new customer
  Future<void> addCustomer(Customer customer);

  // Get all customers belonging to a shopkeeper
  Future<List<Customer>> getCustomers(String ownerUid);

  // Listen for customer list changes
  Stream<List<Customer>> watchCustomers(String ownerUid);

  // Update customer information
  Future<void> updateCustomer(Customer customer);

  // Soft-delete a customer
  Future<void> deleteCustomer(String id, String ownerUid);
}

