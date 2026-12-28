import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:udhaar_khata/features/customers/domain/entities/customer.dart';

import 'package:udhaar_khata/features/ledger/domain/entities/ledger_transaction.dart';

import 'package:udhaar_khata/features/reports/presentation/providers/customer_statement_provider.dart';
import 'package:udhaar_khata/features/reports/presentation/utils/customer_statement_pdf.dart';

class CustomerStatementScreen extends ConsumerStatefulWidget {
  final Customer customer;

  const CustomerStatementScreen({
    super.key,
    required this.customer,
  });

  @override
  ConsumerState<CustomerStatementScreen> createState() =>
      _CustomerStatementScreenState();
}

class _CustomerStatementScreenState
    extends ConsumerState<CustomerStatementScreen> {
  late DateTime startDate;
  late DateTime endDate;

  @override
  void initState() {
    super.initState();

    final now = DateTime.now();

    startDate = DateTime(now.year, now.month, 1);
    endDate = DateTime(now.year, now.month, now.day);
  }

  String formatMoney(int paisa) {
    final absolute = paisa.abs();
    final rupees = absolute ~/ 100;
    final remaining = absolute % 100;

    return '${paisa < 0 ? '-' : ''}Rs. $rupees.${remaining.toString().padLeft(2, '0')}';
  }

  String formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  Future<void> chooseStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: startDate,
      firstDate: DateTime(2020),
      lastDate: endDate,
    );

    if (picked != null) {
      setState(() {
        startDate = DateTime(
          picked.year,
          picked.month,
          picked.day,
        );
      });
    }
  }

  Future<void> chooseEndDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: endDate,
      firstDate: startDate,
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      setState(() {
        endDate = DateTime(
          picked.year,
          picked.month,
          picked.day,
        );
      });
    }
  }

  Widget amountCard({
    required String title,
    required int amount,
    required IconData icon,
    required Color color,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.12),
          child: Icon(icon, color: color),
        ),
        title: Text(title),
        subtitle: Text(
          formatMoney(amount),
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(
        top: 18,
        bottom: 10,
      ),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final params = (
    customerId: widget.customer.id,
    ownerUid: widget.customer.ownerUid,
    startDate: startDate,
    endDate: endDate,
    );

    final statement = ref.watch(
      customerStatementProvider(params),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Customer Statement'),
        actions: [
          IconButton(
            tooltip: 'Refresh Statement',
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.invalidate(
                customerStatementProvider(params),
              );
            },
          ),
          IconButton(
            tooltip: 'Export PDF',
            icon: const Icon(Icons.picture_as_pdf),
            onPressed: () async {
              try {
                final latestStatement = await ref.read(
                  customerStatementProvider(params).future,
                );

                await CustomerStatementPdf.exportAndShare(
                  customer: widget.customer,
                  statement: latestStatement,
                  startDate: startDate,
                  endDate: endDate,
                );
              } catch (error) {
                if (!mounted) return;

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Unable to export PDF: $error',
                    ),
                  ),
                );
              }
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(customerStatementProvider(params));

          await ref.read(
            customerStatementProvider(params).future,
          );
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: Colors.green.shade100,
                      child: Text(
                        widget.customer.name.isNotEmpty
                            ? widget.customer.name[0].toUpperCase()
                            : '?',
                        style: const TextStyle(
                          fontSize: 24,
                          color: Colors.green,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      widget.customer.name,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      widget.customer.phone ?? 'No phone number',
                      style: const TextStyle(
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            sectionTitle('Select Statement Period'),

            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.calendar_month),
                      title: const Text('Start Date'),
                      subtitle: Text(formatDate(startDate)),
                      trailing: const Icon(Icons.edit_calendar),
                      onTap: chooseStartDate,
                    ),
                    const Divider(),
                    ListTile(
                      leading: const Icon(Icons.event),
                      title: const Text('End Date'),
                      subtitle: Text(formatDate(endDate)),
                      trailing: const Icon(Icons.edit_calendar),
                      onTap: chooseEndDate,
                    ),
                  ],
                ),
              ),
            ),

            sectionTitle('Financial Summary'),

            statement.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(40),
                child: Center(
                  child: CircularProgressIndicator(),
                ),
              ),

              error: (error, stackTrace) => Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.error_outline,
                        color: Colors.red,
                        size: 40,
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Unable to load customer statement.',
                      ),
                      const SizedBox(height: 8),
                      Text(
                        error.toString(),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 10),
                      ElevatedButton(
                        onPressed: () {
                          ref.invalidate(
                            customerStatementProvider(params),
                          );
                        },
                        child: const Text('Try Again'),
                      ),
                    ],
                  ),
                ),
              ),

              data: (data) {
                final closing = data.closingBalancePaisa;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    amountCard(
                      title: 'Opening Balance',
                      amount: data.openingBalancePaisa,
                      icon: Icons.account_balance_wallet,
                      color: Colors.blue,
                    ),

                    amountCard(
                      title: 'Total Credit Given',
                      amount: data.totalCreditPaisa,
                      icon: Icons.arrow_upward,
                      color: Colors.orange,
                    ),

                    amountCard(
                      title: 'Total Payments Received',
                      amount: data.totalPaymentsPaisa,
                      icon: Icons.arrow_downward,
                      color: Colors.green,
                    ),

                    amountCard(
                      title: 'Closing Balance',
                      amount: closing,
                      icon: Icons.account_balance,
                      color: closing > 0
                          ? Colors.red
                          : closing < 0
                          ? Colors.green
                          : Colors.blue,
                    ),

                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            Text(
                              closing > 0
                                  ? 'Customer Outstanding'
                                  : closing < 0
                                  ? 'Customer Advance'
                                  : 'Settled Account',
                              style: const TextStyle(
                                color: Colors.grey,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              formatMoney(closing.abs()),
                              style: TextStyle(
                                fontSize: 25,
                                fontWeight: FontWeight.bold,
                                color: closing > 0
                                    ? Colors.red
                                    : Colors.green,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    sectionTitle(
                      'Transactions (${data.transactions.length})',
                    ),

                    if (data.transactions.isEmpty)
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(18),
                          child: Text(
                            'No transactions found in this period.',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    else
                      ...data.transactions.map((transaction) {
                        final isCredit =
                            transaction.type ==
                                TransactionType.creditGiven;

                        return Card(
                          child: ListTile(
                            leading: Icon(
                              isCredit
                                  ? Icons.arrow_upward
                                  : Icons.arrow_downward,
                              color: isCredit
                                  ? Colors.red
                                  : Colors.green,
                            ),
                            title: Text(
                              isCredit
                                  ? 'Credit Given'
                                  : 'Payment Received',
                            ),
                            subtitle: Text(
                              '${formatDate(transaction.occurredAt)}'
                                  '${transaction.description == null ? '' : '\n${transaction.description}'}',
                            ),
                            isThreeLine:
                            transaction.description != null,
                            trailing: Text(
                              '${isCredit ? '+' : '-'}'
                                  '${formatMoney(transaction.amountPaisa)}',
                              style: TextStyle(
                                color: isCredit
                                    ? Colors.red
                                    : Colors.green,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        );
                      }),

                    sectionTitle(
                      'Correction History (${data.corrections.length})',
                    ),

                    if (data.corrections.isEmpty)
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(18),
                          child: Text(
                            'No corrections found for these transactions.',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    else
                      ...data.corrections.map((correction) {
                        return Card(
                          child: ListTile(
                            leading: const Icon(
                              Icons.edit_note,
                              color: Colors.orange,
                            ),
                            title: Text(
                              '${formatMoney(correction.oldAmountPaisa)}'
                                  ' → '
                                  '${formatMoney(correction.newAmountPaisa)}',
                            ),
                            subtitle: Text(
                              'Date: ${formatDate(correction.correctedAt)}'
                                  '\nReason: ${correction.reason}',
                            ),
                            isThreeLine: true,
                          ),
                        );
                      }),

                    const SizedBox(height: 20),

                    Text(
                      'Statement period: ${formatDate(startDate)} - ${formatDate(endDate)}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.grey,
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}