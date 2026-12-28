import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:udhaar_khata/features/customers/domain/entities/customer.dart';
import 'package:udhaar_khata/features/ledger/domain/entities/ledger_transaction.dart';
import 'package:udhaar_khata/features/ledger/presentation/providers/ledger_provider.dart';
import 'package:udhaar_khata/features/ledger/presentation/pages/add_transaction_screen.dart';
import 'package:udhaar_khata/features/ledger/presentation/pages/correct_transaction_screen.dart';
import 'package:udhaar_khata/features/reports/presentation/pages/customer_statement_screen.dart';

class CustomerDetailsScreen extends ConsumerWidget {
  final Customer customer;

  const CustomerDetailsScreen({
    super.key,
    required this.customer,
  });

  String _formatMoney(int paisa) {
    final rupees = paisa ~/ 100;
    final remainingPaisa = paisa % 100;

    return 'Rs. $rupees.${remainingPaisa.toString().padLeft(2, '0')}';
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(icon, color: Colors.green, size: 28),
        title: Text(
          title,
          style: const TextStyle(
            color: Colors.grey,
            fontSize: 13,
          ),
        ),
        subtitle: Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final params = (
    customerId: customer.id,
    ownerUid: customer.ownerUid,
    );

    final transactionsAsync =
    ref.watch(customerTransactionsProvider(params));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Customer Details'),
        centerTitle: true,
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CircleAvatar(
              radius: 42,
              backgroundColor: Colors.green.shade100,
              child: Text(
                customer.name.isNotEmpty
                    ? customer.name[0].toUpperCase()
                    : '?',
                style: const TextStyle(
                  fontSize: 32,
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            const SizedBox(height: 16),

            Center(
              child: Text(
                customer.name,
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            const SizedBox(height: 24),

            const Text(
              'Personal Information',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 12),

            _buildInfoCard(
              icon: Icons.person,
              title: 'Customer Name',
              value: customer.name,
            ),

            _buildInfoCard(
              icon: Icons.phone,
              title: 'Phone Number',
              value: customer.phone ?? 'Not provided',
            ),

            _buildInfoCard(
              icon: Icons.location_on,
              title: 'Address',
              value: customer.address ?? 'Not provided',
            ),

            _buildInfoCard(
              icon: Icons.notes,
              title: 'Notes',
              value: customer.notes ?? 'No notes available',
            ),

            const SizedBox(height: 12),

            OutlinedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => CustomerStatementScreen(
                      customer: customer,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.description),
              label: const Text('View Customer Statement'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              'Ledger Summary',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 12),

            transactionsAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(),
              ),

              error: (error, stackTrace) => Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text('Error loading ledger: $error'),
                ),
              ),

              data: (transactions) {
                int netBalance = 0;
                int totalCredit = 0;
                int totalPayments = 0;

                for (final transaction in transactions) {
                  if (transaction.type ==
                      TransactionType.creditGiven) {
                    netBalance += transaction.amountPaisa;
                    totalCredit += transaction.amountPaisa;
                  } else {
                    netBalance -= transaction.amountPaisa;
                    totalPayments += transaction.amountPaisa;
                  }
                }

                final outstanding =
                netBalance > 0 ? netBalance : 0;

                final advance =
                netBalance < 0 ? -netBalance : 0;

                return Column(
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.account_balance_wallet,
                              size: 40,
                              color: Colors.green,
                            ),

                            const SizedBox(height: 12),

                            Text(
                              outstanding > 0
                                  ? 'Outstanding Balance'
                                  : advance > 0
                                  ? 'Advance Balance'
                                  : 'Settled Balance',
                              style: const TextStyle(
                                fontSize: 16,
                                color: Colors.grey,
                              ),
                            ),

                            const SizedBox(height: 8),

                            Text(
                              _formatMoney(
                                outstanding > 0
                                    ? outstanding
                                    : advance,
                              ),
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: outstanding > 0
                                    ? Colors.red
                                    : advance > 0
                                    ? Colors.green
                                    : Colors.black,
                              ),
                            ),

                            const SizedBox(height: 20),

                            Row(
                              mainAxisAlignment:
                              MainAxisAlignment.spaceAround,
                              children: [
                                Column(
                                  children: [
                                    const Text(
                                      'Total Credit',
                                      style: TextStyle(
                                        color: Colors.grey,
                                      ),
                                    ),
                                    Text(
                                      _formatMoney(totalCredit),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),

                                Column(
                                  children: [
                                    const Text(
                                      'Total Payments',
                                      style: TextStyle(
                                        color: Colors.grey,
                                      ),
                                    ),
                                    Text(
                                      _formatMoney(totalPayments),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    Row(
                      mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Transaction History',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        Text('${transactions.length} records'),
                      ],
                    ),

                    const SizedBox(height: 12),

                    if (transactions.isEmpty)
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(20),
                          child: Column(
                            children: [
                              Icon(
                                Icons.receipt_long,
                                size: 40,
                                color: Colors.grey,
                              ),
                              SizedBox(height: 10),
                              Text(
                                'No transactions yet',
                                style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      ...transactions.map((transaction) {
                        final isCredit =
                            transaction.type ==
                                TransactionType.creditGiven;

                        return Card(
                          margin:
                          const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: isCredit
                                  ? Colors.red.shade100
                                  : Colors.green.shade100,
                              child: Icon(
                                isCredit
                                    ? Icons.arrow_upward
                                    : Icons.arrow_downward,
                                color: isCredit
                                    ? Colors.red
                                    : Colors.green,
                              ),
                            ),

                            title: Text(
                              isCredit
                                  ? 'Credit Given'
                                  : 'Payment Received',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),

                            subtitle: Text(
                              '${transaction.occurredAt.day}/'
                                  '${transaction.occurredAt.month}/'
                                  '${transaction.occurredAt.year}'
                                  '${transaction.description == null ? '' : '\n${transaction.description}'}',
                            ),

                            isThreeLine:
                            transaction.description != null,

                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${isCredit ? '+' : '-'}'
                                      '${_formatMoney(transaction.amountPaisa)}',
                                  style: TextStyle(
                                    color: isCredit
                                        ? Colors.red
                                        : Colors.green,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),

                                PopupMenuButton<String>(
                                  onSelected: (value) {
                                    if (value == 'correct') {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              CorrectTransactionScreen(
                                                transaction: transaction,
                                                ownerUid: customer.ownerUid,
                                              ),
                                        ),
                                      );
                                    }
                                  },
                                  itemBuilder: (context) => [
                                    const PopupMenuItem<String>(
                                      value: 'correct',
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.edit,
                                            size: 20,
                                          ),
                                          SizedBox(width: 8),
                                          Text(
                                            'Correct Transaction',
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                  ],
                );
              },
            ),
          ],
        ),
      ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AddTransactionScreen(
                customerId: customer.id,
                ownerUid: customer.ownerUid,
              ),
            ),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Add Transaction'),
      ),
    );
  }
}