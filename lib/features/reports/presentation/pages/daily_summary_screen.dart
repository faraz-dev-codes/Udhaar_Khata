
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:udhaar_khata/features/reports/presentation/providers/daily_summary_provider.dart';

class DailySummaryScreen extends ConsumerStatefulWidget {
  final String ownerUid;

  const DailySummaryScreen({
    super.key,
    required this.ownerUid,
  });

  @override
  ConsumerState<DailySummaryScreen> createState() =>
      _DailySummaryScreenState();
}

class _DailySummaryScreenState
    extends ConsumerState<DailySummaryScreen> {
  DateTime selectedDate = DateTime.now();

  String formatRupees(int paisa) {
    final rupees = paisa ~/ 100;
    final remainingPaisa = paisa.abs() % 100;

    return 'Rs. ${paisa < 0 ? '-' : ''}$rupees.${remainingPaisa.toString().padLeft(2, '0')}';
  }

  String formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  void changeDate(int days) {
    setState(() {
      selectedDate = DateTime(
        selectedDate.year,
        selectedDate.month,
        selectedDate.day + days,
      );
    });
  }

  Future<void> selectDate() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (pickedDate != null) {
      setState(() {
        selectedDate = pickedDate;
      });
    }
  }

  Widget summaryCard({
    required String title,
    required String amount,
    required IconData icon,
    required Color color,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.12),
              child: Icon(
                icon,
                color: color,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    amount,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final params = (
    ownerUid: widget.ownerUid,
    date: selectedDate,
    );

    final summary = ref.watch(
      dailySummaryProvider(params),
    );

    final today = DateTime.now();

    final isToday =
        selectedDate.year == today.year &&
            selectedDate.month == today.month &&
            selectedDate.day == today.day;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daily Summary'),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(dailySummaryProvider(params));

          await ref.read(
            dailySummaryProvider(params).future,
          );
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => changeDate(-1),
                      icon: const Icon(
                        Icons.chevron_left,
                      ),
                    ),
                    Expanded(
                      child: InkWell(
                        onTap: selectDate,
                        child: Column(
                          children: [
                            const Text(
                              'Selected Date',
                              style: TextStyle(
                                color: Colors.grey,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Row(
                              mainAxisAlignment:
                              MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.calendar_month,
                                  size: 19,
                                ),
                                const SizedBox(width: 7),
                                Text(
                                  formatDate(selectedDate),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: isToday
                          ? null
                          : () => changeDate(1),
                      icon: const Icon(
                        Icons.chevron_right,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            summary.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(40),
                child: Center(
                  child: CircularProgressIndicator(),
                ),
              ),

              error: (error, stackTrace) => Column(
                children: [
                  const Icon(
                    Icons.error_outline,
                    color: Colors.red,
                    size: 40,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Unable to load daily summary.',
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
                        dailySummaryProvider(params),
                      );
                    },
                    child: const Text('Try Again'),
                  ),
                ],
              ),

              data: (data) {
                return Column(
                  children: [
                    summaryCard(
                      title: 'Total Credit Given',
                      amount: formatRupees(
                        data.totalCreditPaisa,
                      ),
                      icon: Icons.arrow_upward,
                      color: Colors.orange,
                    ),

                    summaryCard(
                      title: 'Total Payments Received',
                      amount: formatRupees(
                        data.totalPaymentsPaisa,
                      ),
                      icon: Icons.arrow_downward,
                      color: Colors.green,
                    ),

                    summaryCard(
                      title: 'Daily Net',
                      amount: formatRupees(
                        data.dailyNetPaisa,
                      ),
                      icon: Icons.account_balance_wallet,
                      color: data.dailyNetPaisa >= 0
                          ? Colors.blue
                          : Colors.purple,
                    ),

                    summaryCard(
                      title: 'Daily Outstanding',
                      amount: formatRupees(
                        data.outstandingPaisa,
                      ),
                      icon: Icons.pending_actions,
                      color: Colors.red,
                    ),

                    summaryCard(
                      title: 'Daily Advance',
                      amount: formatRupees(
                        data.advancePaisa,
                      ),
                      icon: Icons.savings,
                      color: Colors.teal,
                    ),

                    summaryCard(
                      title: 'Total Transactions',
                      amount: data.totalTransactions.toString(),
                      icon: Icons.receipt_long,
                      color: Colors.indigo,
                    ),

                    const SizedBox(height: 12),

                    if (data.totalTransactions == 0)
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
                                'No transactions found for this date.',
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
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
