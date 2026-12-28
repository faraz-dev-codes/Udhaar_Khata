
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:udhaar_khata/core/database/database_provider.dart';
import 'package:udhaar_khata/features/auth/presentation/providers/auth_provider.dart';
import 'package:udhaar_khata/features/customers/domain/entities/customer.dart';
import 'package:udhaar_khata/features/customers/presentation/providers/customer_provider.dart';
import 'package:udhaar_khata/features/customers/presentation/pages/add_customer_screen.dart';
import 'package:udhaar_khata/features/customers/presentation/pages/edit_customer_screen.dart';
import 'package:udhaar_khata/features/customers/presentation/pages/customer_details_screen.dart';
import 'package:udhaar_khata/features/reports/presentation/pages/daily_summary_screen.dart';
import 'package:udhaar_khata/features/voice_entry/presentation/pages/voice_entry_screen.dart';

class CustomerListScreen extends ConsumerStatefulWidget {
  final String ownerUid;

  const CustomerListScreen({
    super.key,
    required this.ownerUid,
  });

  @override
  ConsumerState<CustomerListScreen> createState() =>
      _CustomerListScreenState();
}

class _CustomerListScreenState
    extends ConsumerState<CustomerListScreen> {
  final TextEditingController searchController =
  TextEditingController();

  String searchQuery = '';

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void _openAddCustomerScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddCustomerScreen(
          ownerUid: widget.ownerUid,
        ),
      ),
    );
  }

  void _openDailySummaryScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DailySummaryScreen(
          ownerUid: widget.ownerUid,
        ),
      ),
    );
  }

  void _openVoiceEntryScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const VoiceEntryScreen(),
      ),
    );
  }

  Future<void> _logout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Logout?'),
        content: const Text(
          'Are you sure you want to logout?',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, false);
            },
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, true);
            },
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (shouldLogout != true || !mounted) return;

    try {
      await ref.read(authRepositoryProvider).signOut();
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Logout failed: $error'),
        ),
      );
    }
  }

  Future<void> _confirmDeleteCustomer(
      Customer customer,
      ) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Customer?'),
        content: Text(
          'Are you sure you want to delete ${customer.name}?',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, false);
            },
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, true);
            },
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (shouldDelete != true || !mounted) return;

    try {
      final repository = ref.read(customerRepositoryProvider);

      await repository.deleteCustomer(
        customer.id,
        widget.ownerUid,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${customer.name} deleted successfully!',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error deleting customer: $error'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final customersAsync = ref.watch(
      customersProvider(widget.ownerUid),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Customers'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Voice Entry',
            icon: const Icon(Icons.mic),
            onPressed: _openVoiceEntryScreen,
          ),
          IconButton(
            tooltip: 'Daily Summary',
            icon: const Icon(Icons.assessment),
            onPressed: _openDailySummaryScreen,
          ),
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout),
            onPressed: _logout,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: searchController,
              decoration: InputDecoration(
                hintText: 'Search customers...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                suffixIcon: searchQuery.isNotEmpty
                    ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    searchController.clear();
                    setState(() {
                      searchQuery = '';
                    });
                  },
                )
                    : null,
              ),
              onChanged: (value) {
                setState(() {
                  searchQuery = value.trim().toLowerCase();
                });
              },
            ),
          ),
          Expanded(
            child: customersAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(),
              ),
              error: (error, stackTrace) => Center(
                child: Text(
                  'Error loading customers:\n$error',
                  textAlign: TextAlign.center,
                ),
              ),
              data: (customers) {
                final filteredCustomers =
                customers.where((customer) {
                  final name = customer.name.toLowerCase();
                  final phone =
                  (customer.phone ?? '').toLowerCase();

                  return name.contains(searchQuery) ||
                      phone.contains(searchQuery);
                }).toList();

                if (filteredCustomers.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.people_outline,
                          size: 70,
                          color: Colors.grey,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          customers.isEmpty
                              ? 'No customers yet'
                              : 'No matching customers found',
                          style: const TextStyle(
                            fontSize: 18,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                  ),
                  itemCount: filteredCustomers.length,
                  itemBuilder: (context, index) {
                    final customer = filteredCustomers[index];

                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: CircleAvatar(
                          child: Text(
                            customer.name.isNotEmpty
                                ? customer.name[0].toUpperCase()
                                : '?',
                          ),
                        ),
                        title: Text(
                          customer.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Text(
                          customer.phone ?? 'No phone number',
                        ),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  CustomerDetailsScreen(
                                    customer: customer,
                                  ),
                            ),
                          );
                        },
                        trailing: PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'edit') {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      EditCustomerScreen(
                                        customer: customer,
                                      ),
                                ),
                              );
                            } else if (value == 'delete') {
                              _confirmDeleteCustomer(customer);
                            }
                          },
                          itemBuilder: (context) => [
                            const PopupMenuItem(
                              value: 'edit',
                              child: Row(
                                children: [
                                  Icon(Icons.edit),
                                  SizedBox(width: 10),
                                  Text('Edit'),
                                ],
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'delete',
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.delete,
                                    color: Colors.red,
                                  ),
                                  SizedBox(width: 10),
                                  Text('Delete'),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddCustomerScreen,
        icon: const Icon(Icons.person_add),
        label: const Text('Add Customer'),
      ),
    );
  }
}
